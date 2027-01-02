import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:fastaval_app/controllers/app.controller.dart';
import 'package:fastaval_app/models/activity.model.dart';
import 'package:fastaval_app/models/boardgame.model.dart';
import 'package:fastaval_app/services/activities.service.dart';
import 'package:fastaval_app/services/config.service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class BoardGameController extends GetxController {
  final appCtrl = Get.find<AppController>();
  final ActivitiesService activitiesService = ActivitiesService();

  RxList<Activity> availableBoardgames = <Activity>[].obs;
  RxList<Activity> chosenBoardgames = <Activity>[].obs;
  RxList boardgameList = [].obs;
  RxList filteredList = [].obs;
  RxInt listUpdatedAt = 0.obs;
  RxBool showSearchClear = false.obs;
  RxBool isLoading = false.obs;
  final rankingsReady = false.obs;
  final rankingsLoading = false.obs;

  Future<void> init() async {
    getBoardGames();
    if (appCtrl.loggedIn.value && !rankingsReady.value)
      await fetchAndSetInitialRankings();
  }

  void getBoardGames() {
    fetchBoardgames().then(_updateBoardgameList, onError: (Object _) {});
  }

  void _updateBoardgameList(List<Boardgame> gamesList) {
    boardgameList(gamesList);
    listUpdatedAt((DateTime.now().millisecondsSinceEpoch / 1000).round());
  }

  void applyFilterToList([String? filter]) {
    showSearchClear(filter != null && filter.isNotEmpty);

    filteredList(
      filter != null && filter.isNotEmpty
          ? boardgameList
              .where(
                (game) =>
                    game.name.toLowerCase().contains(filter.toLowerCase()),
              )
              .toList()
          : boardgameList,
    );
  }

  void onReorder(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final Activity item = chosenBoardgames.removeAt(oldIndex);
    chosenBoardgames.insert(newIndex, item);
  }

  void acceptItem(Activity item) {
    chosenBoardgames.add(item);
    availableBoardgames.remove(item);
  }

  void removeItem(Activity item) {
    availableBoardgames.add(item);
    chosenBoardgames.remove(item);
  }

  void addItem(Activity item) {
    chosenBoardgames.add(item);
    availableBoardgames.remove(item);
  }

  void clearPrivateRankings() {
    rankingsReady.value = false;
    rankingsLoading.value = false;
    isLoading.value = false;
    availableBoardgames.clear();
    chosenBoardgames.clear();
  }

  Future<void> sendBoardgameRankings(int id, String pass) async {
    final endpoint = appCtrl.sessionApi;
    final generation = appCtrl.sessionGeneration;
    if (endpoint == null) return;
    if (!rankingsReady.value ||
        rankingsLoading.value ||
        isLoading.value ||
        !appCtrl.loggedIn.value ||
        appCtrl.user.id != id ||
        appCtrl.user.password != pass) return;
    isLoading(true);
    var url = Uri.parse('$endpoint/boardgamerankings');
    var request = http.MultipartRequest('POST', url);

    request.fields['id'] = id.toString();
    request.fields['pass'] = pass.toString();

    if (chosenBoardgames.isEmpty) {
      request.fields['rankings[0]'] = "null";
    } else {
      for (int i = 0; i < chosenBoardgames.length; i++) {
        request.fields['rankings[$i]'] = chosenBoardgames[i].id.toString();
      }
    }

    try {
      var response = await request.send();
      if (!appCtrl.isCurrentSession(generation, endpoint)) return;
      if (chosenBoardgames.isEmpty && response.statusCode == 500) {
        Fluttertoast.showToast(msg: tr("boardgames.vote.reset"));
      } else if (response.statusCode == 200) {
        Fluttertoast.showToast(msg: tr("boardgames.vote.successful"));
      } else {
        Fluttertoast.showToast(msg: tr('boardgames.vote.failed'));
      }
    } catch (e) {
      if (appCtrl.isCurrentSession(generation, endpoint)) {
        Fluttertoast.showToast(msg: tr('boardgames.vote.failed'));
      }
    } finally {
      if (appCtrl.isCurrentSession(generation, endpoint)) isLoading(false);
    }
  }

  Future<void> fetchAndSetInitialRankings() async {
    final endpoint = appCtrl.sessionApi;
    final generation = appCtrl.sessionGeneration;
    if (endpoint == null) return;
    if (!appCtrl.loggedIn.value ||
        appCtrl.user.id <= 0 ||
        rankingsLoading.value) return;
    final userId = appCtrl.user.id;
    rankingsReady.value = false;
    rankingsLoading.value = true;
    try {
      final program = await activitiesService.fetchProgram().timeout(
            const Duration(seconds: 15),
          );
      var boardgameList = program.activities
          .where((item) => item.type == "braet")
          .toList()
        ..sort((a, b) => a.titleDa.compareTo(b.titleDa));

      if (!appCtrl.isCurrentSession(generation, endpoint)) return;
      var url = Uri.parse('$endpoint/boardgamerankings?id=$userId');
      var response = await http.get(url).timeout(const Duration(seconds: 15));

      if (!appCtrl.isCurrentSession(generation, endpoint) ||
          appCtrl.user.id != userId) return;
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        List<dynamic> rankings = data['rankings'] ?? [];

        availableBoardgames(boardgameList);
        chosenBoardgames.clear();

        for (var rankingId in rankings) {
          Activity? game = availableBoardgames.firstWhereOrNull(
            (game) => game.id == rankingId,
          );
          if (game != null) {
            chosenBoardgames.add(game);
            availableBoardgames.remove(game);
          }
        }
        rankingsReady.value = true;
      } else {
        Fluttertoast.showToast(msg: tr("boardgames.vote.failedFetch"));
      }
    } catch (e) {
      if (appCtrl.isCurrentSession(generation, endpoint)) {
        Fluttertoast.showToast(msg: tr('boardgames.vote.failedFetch'));
      }
    } finally {
      if (appCtrl.isCurrentSession(generation, endpoint))
        rankingsLoading.value = false;
    }
  }
}

Future<List<Boardgame>> fetchBoardgames() async {
  var response = await http
      .get(Uri.parse('$baseUrl/v1/boardgames'))
      .timeout(const Duration(seconds: 15));

  if (response.statusCode == 200) {
    var boardgames = (jsonDecode(response.body) as List)
        .map((game) => Boardgame.fromJson(game))
        .toList();

    boardgames.sort((a, b) => a.name.compareTo(b.name));

    return boardgames;
  }

  throw Exception('Failed to load board games');
}
