import 'package:flutter/foundation.dart';
import 'package:lms/core/network/api_service.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';
import 'package:lms/features/comp_off/data/models/comp_off_summary.dart';

class CompOffApiService {
  CompOffApiService(this._api);

  final ApiService _api;

  Future<CompOffSummary> getMy() async {
    try {
      final res = await _api.get('/comp-off/my');
      if (res is! Map) {
        throw Exception('Invalid Comp-Off summary response');
      }
      return CompOffSummary.fromJson(Map<String, dynamic>.from(res));
    } catch (e) {
      debugPrint('❌ CompOff getMy: $e');
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<CompOffSummary> syncMy({
    int? month,
    int? year,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (startDate != null && endDate != null) {
        body['startDate'] = startDate;
        body['endDate'] = endDate;
      } else if (month != null && year != null) {
        body['month'] = month;
        body['year'] = year;
      }

      final res = await _api.post('/comp-off/my/sync', body);
      if (res is! Map) {
        throw Exception('Invalid Comp-Off sync response');
      }
      return CompOffSummary.fromJson(Map<String, dynamic>.from(res));
    } catch (e) {
      debugPrint('❌ CompOff syncMy: $e');
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> claim(List<String> entryIds, {String? remarks}) async {
    try {
      final body = <String, dynamic>{
        'entryIds': entryIds,
        if (remarks != null && remarks.trim().isNotEmpty)
          'remarks': remarks.trim(),
      };
      await _api.post('/comp-off/claim', body);
    } catch (e) {
      debugPrint('❌ CompOff claim: $e');
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<List<CompOffEntry>> getClaims({String status = 'all'}) async {
    try {
      final res = await _api.get(
        '/comp-off/claims',
        queryParams: {'status': status},
      );
      if (res is Map && res['entries'] is List) {
        return (res['entries'] as List)
            .whereType<Map>()
            .map((e) => CompOffEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (res is List) {
        return res
            .whereType<Map>()
            .map((e) => CompOffEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return const [];
    } catch (e) {
      debugPrint('❌ CompOff getClaims: $e');
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<CompOffEntry> updateStatus(
    String id, {
    required String status,
    String? remarks,
  }) async {
    try {
      final body = <String, dynamic>{
        'status': status,
        if (remarks != null) 'remarks': remarks,
      };
      final res = await _api.patch('/comp-off/$id/status', body);
      if (res is Map && res['entry'] is Map) {
        return CompOffEntry.fromJson(
          Map<String, dynamic>.from(res['entry'] as Map),
        );
      }
      if (res is Map) {
        return CompOffEntry.fromJson(Map<String, dynamic>.from(res));
      }
      throw Exception('Invalid Comp-Off status response');
    } catch (e) {
      debugPrint('❌ CompOff updateStatus: $e');
      throw Exception(e.toString().replaceAll('Exception: ', ''));
    }
  }
}
