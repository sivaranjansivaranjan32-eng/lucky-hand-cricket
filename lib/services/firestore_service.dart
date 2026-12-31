import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/firebase_config.dart';

class FirestoreException implements Exception {
  final int statusCode;
  final String message;
  const FirestoreException(this.statusCode, this.message);

  String get friendlyMessage {
    if (statusCode == 403) {
      return 'Cloud database permission denied (403). Firestore security rules must be deployed on strategic-purpose-w3zd3 / lucky-hand-cricket-db.';
    }
    if (statusCode == 409) {
      return 'This record was already created or updated by another player. Please refresh and try again.';
    }
    if (statusCode == 401) {
      return 'Your session expired. Please sign out and sign in again.';
    }
    return message;
  }

  @override
  String toString() => 'Firestore error ($statusCode): $friendlyMessage';
}

class FirestoreDoc {
  final String id;
  final Map<String, dynamic> data;
  final String? updateTime;

  const FirestoreDoc({
    required this.id,
    required this.data,
    this.updateTime,
  });
}

/// Pure-Dart client for the named Firestore Enterprise database (`lucky-hand-cricket-db`).
/// Handles typed Firestore REST Value encoding/decoding, queries, timeouts, and atomic server timestamps.
class FirestoreService {
  static const Duration _timeout = Duration(seconds: 15);

  Map<String, String> _headers(String idToken) => {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      };

  static Map<String, dynamic> encodeValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is DateTime) {
      return {'timestampValue': value.toUtc().toIso8601String()};
    }
    if (value is String) return {'stringValue': value};
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map(encodeValue).toList(),
        }
      };
    }
    if (value is Map) {
      final fields = <String, dynamic>{};
      value.forEach((k, v) {
        fields[k.toString()] = encodeValue(v);
      });
      return {
        'mapValue': {'fields': fields}
      };
    }
    return {'stringValue': value.toString()};
  }

  static dynamic decodeValue(Map<String, dynamic> raw) {
    if (raw.containsKey('nullValue')) return null;
    if (raw.containsKey('booleanValue')) return raw['booleanValue'] == true;
    if (raw.containsKey('integerValue')) {
      return int.tryParse('${raw['integerValue']}') ?? 0;
    }
    if (raw.containsKey('doubleValue')) {
      return (raw['doubleValue'] as num).toDouble();
    }
    if (raw.containsKey('timestampValue')) {
      return DateTime.tryParse('${raw['timestampValue']}')?.toUtc() ??
          DateTime.now().toUtc();
    }
    if (raw.containsKey('stringValue')) return raw['stringValue'].toString();
    if (raw.containsKey('arrayValue')) {
      final vals = raw['arrayValue']?['values'];
      if (vals is List) {
        return vals
            .whereType<Map>()
            .map((e) => decodeValue(Map<String, dynamic>.from(e)))
            .toList();
      }
      return <dynamic>[];
    }
    if (raw.containsKey('mapValue')) {
      final fields = raw['mapValue']?['fields'];
      final out = <String, dynamic>{};
      if (fields is Map) {
        fields.forEach((k, v) {
          if (v is Map) {
            out[k.toString()] = decodeValue(Map<String, dynamic>.from(v));
          }
        });
      }
      return out;
    }
    return null;
  }

  static Map<String, dynamic> encodeFields(Map<String, dynamic> data) {
    final out = <String, dynamic>{};
    data.forEach((k, v) => out[k] = encodeValue(v));
    return out;
  }

  static Map<String, dynamic> decodeDocument(Map<String, dynamic> doc) {
    final out = <String, dynamic>{};
    final fields = doc['fields'];
    if (fields is Map) {
      fields.forEach((k, v) {
        if (v is Map) {
          out[k.toString()] = decodeValue(Map<String, dynamic>.from(v));
        }
      });
    }
    return out;
  }

  String _docIdFromName(String name) => name.split('/').last;

  Future<FirestoreDoc?> getDocument({
    required String idToken,
    required String path,
  }) async {
    final uri = Uri.parse('${FirebaseConfig.firestoreDocumentsBase}/$path');
    final res = await http.get(uri, headers: _headers(idToken)).timeout(_timeout);
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return FirestoreDoc(
      id: _docIdFromName('${json['name'] ?? path}'),
      data: decodeDocument(json),
      updateTime: json['updateTime']?.toString(),
    );
  }

  Future<void> setDocument({
    required String idToken,
    required String path,
    required Map<String, dynamic> data,
    bool createOnly = false,
    List<String> serverTimestampFields = const [],
  }) async {
    final docName =
        'projects/${FirebaseConfig.projectId}/databases/${FirebaseConfig.databaseId}/documents/$path';
    final cleanData = Map<String, dynamic>.from(data);
    for (final f in serverTimestampFields) {
      cleanData.remove(f);
    }

    final write = <String, dynamic>{
      'update': {
        'name': docName,
        'fields': encodeFields(cleanData),
      },
      if (serverTimestampFields.isNotEmpty)
        'updateTransforms': serverTimestampFields
            .map((f) => {'fieldPath': f, 'setToServerValue': 'REQUEST_TIME'})
            .toList(),
      if (createOnly) 'currentDocument': {'exists': false},
    };

    final uri = Uri.parse(FirebaseConfig.firestoreCommitUrl);
    final res = await http
        .post(
          uri,
          headers: _headers(idToken),
          body: jsonEncode({
            'writes': [write]
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }
  }

  Future<void> updateDocument({
    required String idToken,
    required String path,
    required Map<String, dynamic> data,
    List<String> serverTimestampFields = const [],
    String? expectedUpdateTime,
  }) async {
    final docName =
        'projects/${FirebaseConfig.projectId}/databases/${FirebaseConfig.databaseId}/documents/$path';
    final cleanData = Map<String, dynamic>.from(data);
    for (final f in serverTimestampFields) {
      cleanData.remove(f);
    }
    final maskPaths = cleanData.keys.toList();

    final write = <String, dynamic>{
      'update': {
        'name': docName,
        'fields': encodeFields(cleanData),
      },
      'updateMask': {'fieldPaths': maskPaths},
      if (serverTimestampFields.isNotEmpty)
        'updateTransforms': serverTimestampFields
            .map((f) => {'fieldPath': f, 'setToServerValue': 'REQUEST_TIME'})
            .toList(),
      'currentDocument': expectedUpdateTime != null
          ? {'updateTime': expectedUpdateTime}
          : {'exists': true},
    };

    final uri = Uri.parse(FirebaseConfig.firestoreCommitUrl);
    final res = await http
        .post(
          uri,
          headers: _headers(idToken),
          body: jsonEncode({
            'writes': [write]
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }
  }

  Future<void> commitBatch({
    required String idToken,
    required List<Map<String, dynamic>> writes,
  }) async {
    final uri = Uri.parse(FirebaseConfig.firestoreCommitUrl);
    final res = await http
        .post(
          uri,
          headers: _headers(idToken),
          body: jsonEncode({'writes': writes}),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }
  }

  Future<void> deleteDocument({
    required String idToken,
    required String path,
  }) async {
    final uri = Uri.parse('${FirebaseConfig.firestoreDocumentsBase}/$path');
    final res = await http.delete(uri, headers: _headers(idToken)).timeout(_timeout);
    if (res.statusCode != 200 && res.statusCode != 404) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }
  }

  Future<List<FirestoreDoc>> queryCollection({
    required String idToken,
    required String collectionId,
    String? parentDocumentPath,
    String? whereField,
    String whereOp = 'EQUAL',
    dynamic whereValue,
    List<Map<String, dynamic>> additionalFilters = const [],
    String? orderByField,
    bool descending = false,
    int limit = 50,
  }) async {
    final baseUrl = parentDocumentPath != null
        ? '${FirebaseConfig.firestoreDocumentsBase}/$parentDocumentPath:runQuery'
        : FirebaseConfig.firestoreRunQueryUrl;

    final query = <String, dynamic>{
      'from': [
        {'collectionId': collectionId}
      ],
      'limit': limit,
    };

    final filters = <Map<String, dynamic>>[];
    if (whereField != null) {
      filters.add({
        'fieldFilter': {
          'field': {'fieldPath': whereField},
          'op': whereOp,
          'value': encodeValue(whereValue),
        }
      });
    }
    for (final f in additionalFilters) {
      filters.add({
        'fieldFilter': {
          'field': {'fieldPath': f['field']},
          'op': f['op'] ?? 'EQUAL',
          'value': encodeValue(f['value']),
        }
      });
    }

    if (filters.length == 1) {
      query['where'] = filters.first;
    } else if (filters.length > 1) {
      query['where'] = {
        'compositeFilter': {
          'op': 'AND',
          'filters': filters,
        }
      };
    }

    if (orderByField != null) {
      query['orderBy'] = [
        {
          'field': {'fieldPath': orderByField},
          'direction': descending ? 'DESCENDING' : 'ASCENDING',
        }
      ];
    }

    final res = await http
        .post(
          Uri.parse(baseUrl),
          headers: _headers(idToken),
          body: jsonEncode({'structuredQuery': query}),
        )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      throw FirestoreException(res.statusCode, _extractErr(res.body));
    }

    final list = jsonDecode(res.body);
    if (list is! List) return const [];
    final docs = <FirestoreDoc>[];
    for (final item in list) {
      if (item is Map && item['document'] is Map) {
        final docMap = Map<String, dynamic>.from(item['document'] as Map);
        docs.add(FirestoreDoc(
          id: _docIdFromName('${docMap['name'] ?? ''}'),
          data: decodeDocument(docMap),
          updateTime: docMap['updateTime']?.toString(),
        ));
      }
    }
    return docs;
  }

  String _extractErr(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is Map && j['error'] is Map) {
        return '${j['error']['message'] ?? raw}';
      }
      if (j is List && j.isNotEmpty && j.first is Map) {
        return '${j.first['error']?['message'] ?? raw}';
      }
    } catch (_) {}
    return raw.length > 200 ? raw.substring(0, 200) : raw;
  }
}
