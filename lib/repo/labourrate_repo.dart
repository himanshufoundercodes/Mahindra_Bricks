import 'package:flutter/foundation.dart';
import 'package:mahindra_bricks/core/constant/api_constant.dart';
import 'package:mahindra_bricks/helper/network/base_api_services.dart';
import 'package:mahindra_bricks/helper/network/network_api_services.dart';

class LabourRateRepo {
  final BaseApiServices _apiServices = NetworkApiServices();

  Future<dynamic> labourRateApi(dynamic data, String labourId) async {
    try {
      dynamic response = await _apiServices.getPostApiResponse(
        ApiConstants.updateLabourRateUrl,
        data,
      );
      return response;
    } catch (e) {
      if (kDebugMode) {
        print('Error occurred during RateApi: $e');
      }
      rethrow;
    }
  }
}
