import 'package:get/get.dart';
import '../models/organization.dart';
import '../services/queue_api_service.dart';

class HomeController extends GetxController {
  HomeController({required this._queueApi});

  final QueueApiService _queueApi;

  final RxList<Organization> organizations = <Organization>[].obs;
  final RxString searchQuery = ''.obs;
  final RxString selectedCategory = 'all'.obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  Future<void> loadOrganizations() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final result = await _queueApi.getOrganizations(
        search: searchQuery.value,
        type: selectedCategory.value,
      );
      organizations.assignAll(result);
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void setCategory(String categoryId) {
    selectedCategory.value = categoryId;
    loadOrganizations();
  }

  void setSearchQuery(String query) {
    searchQuery.value = query;
    loadOrganizations();
  }
}
