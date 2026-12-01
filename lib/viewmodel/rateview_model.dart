import 'package:flutter/material.dart';
import 'package:mahindra_bricks/repo/labourrate_repo.dart';

class RateViewModel with ChangeNotifier {
  final LabourRateRepo _labourRateRepo = LabourRateRepo();

  bool _loading = false;
  bool get loading => _loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Future<bool> labourRateApi({
    required dynamic labourId,
    required String wageType, // "contract" or "daily"
    num perBrickRate = 0,
    num dailyRate = 0,
  }) async {
    _loading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final int parsedLabourId = labourId is int
          ? labourId
          : (int.tryParse(labourId.toString()) ?? 0);

      var data = {
        "labour_id": parsedLabourId,
        "wage_type": wageType,
        if (wageType == "contract") "per_brick_rate": perBrickRate,
        if (wageType == "daily") ...{
          "daily_rate": dailyRate,
          "per_brick_rate": 0,
        },
      };

      debugPrint("Labour Rate Payload: $data");

      final response = await _labourRateRepo.labourRateApi(
        data,
        parsedLabourId.toString(),
      );

      debugPrint("Labour Rate API Success: $response");
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint("Labour Rate API Error: $e");
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
