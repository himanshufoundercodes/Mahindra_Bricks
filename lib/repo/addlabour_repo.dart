import 'package:flutter/foundation.dart';
import 'package:mahindra_bricks/core/constant/api_constant.dart';
import 'package:mahindra_bricks/helper/network/base_api_services.dart';
import 'package:mahindra_bricks/helper/network/network_api_services.dart';

import '../model/addlabour_model.dart';
class AddlabourRepo{
  final BaseApiServices _apiServices = NetworkApiServices();

  Future<AddlabourModel> addlabourApi(dynamic data) async {
    try {
      debugPrint("AddLabourRepo URL: ${ApiConstants.addlabourUrl}");
      debugPrint("AddLabourRepo Request Data: $data");

      dynamic response =
      await _apiServices.getPostApiResponse(ApiConstants.addlabourUrl, data);

      debugPrint("AddLabourRepo Response: $response");

      return AddlabourModel.fromJson(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error occurred during addlabourApi: $e');
      }
      rethrow;
    }
  }
}
