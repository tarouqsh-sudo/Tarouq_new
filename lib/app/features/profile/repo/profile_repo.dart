import 'package:tarouq/app/features/home/view/tabs/posts_tab/model/post_list_model.dart';
import 'package:tarouq/app/features/profile/models/dto/update_passwrod_dto.dart';
import 'package:tarouq/app/features/profile/models/dto/update_profile_dto.dart';
import 'package:tarouq/app/features/profile/models/switch_role_model.dart';
import 'package:tarouq/core/api/api_client.dart';
import 'package:tarouq/core/api/endpoints.dart';
import 'package:tarouq/core/database/models/user_model.dart';

class ProfileRepo {
  Future<UserModel> fetchProfile({int? uid}) async {
    var res = await ApiClient()
        .defaultRequest(Endpoints.profile(uid), {}, method: HttpMethod.get);
    return UserModel.fromJson(res['data']);
  }

  Future<PostListData> fetchPersonalPosts(
      {required int? page, int? uid}) async {
    var res = await ApiClient().defaultRequest(
        Endpoints.personalPosts(page: page, uid: uid), {},
        method: HttpMethod.get);
    return PostsListModel.fromJson(res).data;
  }

  Future<void> updatePasswordProfile({required UpdatePasswordDto dto}) async {
    await ApiClient().defaultRequest(
        Endpoints.updatePasswordProfile, dto.toJson(),
        method: HttpMethod.post);
  }

  Future<UserModel> updateProfile({required UpdateProfileDto dto}) async {
    var res;
    if (dto.image != null) {
      final data = dto.toJson();
      // A form can't carry an empty list (uploadMedia drops it), and a
      // missing field keeps the specializations: '' clears them.
      final specializations = data['poet_specialization_id'];
      if (specializations is List && specializations.isEmpty) {
        data['poet_specialization_id'] = '';
      }
      res = await ApiClient().uploadMedia(
          endpoint: Endpoints.updateProfile,
          filePath: dto.image!.path,
          fileName: 'image',
          additionalData: data,
          method: HttpMethod.post);
    } else {
      res = await ApiClient().defaultRequest(
          Endpoints.updateProfile, dto.toJson(),
          method: HttpMethod.post);
    }
    return UserModel.fromJson(res['data']);
  }

  Future<SwitchRoleResult> switchRole(SwitchRoleDto dto) async {
    final res = await ApiClient().defaultRequest(Endpoints.switchRole, dto.toJson());
    return SwitchRoleResult.fromJson(res);
  }
}
