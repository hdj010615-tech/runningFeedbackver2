import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/mypage_summary.dart';
import '../repositories/mypage_repository.dart';

const String kInitialStarterTier = 'BRONZE';

MyPageSummary createInitialMyPageSummary(String nickname) {
  return MyPageSummary(
    nickname: nickname,
    profileImageUrl: null,
    soloDistanceKm: 0.0,
    raidDistanceKm: 0.0,
    attendanceStreak: 0,
    isCheckedInToday: false,
    totalRaidCount: 0,
    tier: kInitialStarterTier,
    avgPace: "--'--\"",
    recentRuns: const <RunRecordItem>[],
  );
}

final mypageProvider =
    StateNotifierProvider<MyPageNotifier, AsyncValue<MyPageSummary>>((ref) {
  final nickname = ref.watch(authProvider).user?.nickname ?? '러너';
  return MyPageNotifier(ref.watch(mypageRepositoryProvider), nickname);
});

class MyPageNotifier extends StateNotifier<AsyncValue<MyPageSummary>> {
  final MyPageRepository _repo;
  final String _nickname;
  int _nextRunId = 1;

  MyPageNotifier(this._repo, this._nickname)
      : super(AsyncValue.data(createInitialMyPageSummary(_nickname))) {
    load();
  }

  Future<void> load() async {
    final current = state.value ?? createInitialMyPageSummary(_nickname);
    state = AsyncValue.data(current);
  }

  void resetToStarterState() {
    _nextRunId = 1;
    state = AsyncValue.data(createInitialMyPageSummary(_nickname));
  }

  void checkIn() {
    final current = state.value ?? createInitialMyPageSummary(_nickname);
    if (current.isCheckedInToday) return;

    state = AsyncValue.data(
      current.copyWith(
        attendanceStreak: current.attendanceStreak + 1,
        isCheckedInToday: true,
      ),
    );
  }

  Future<void> updateProfileImage(String path) async {
    final current = state.value ?? createInitialMyPageSummary(_nickname);
    state = AsyncValue.data(
      current.copyWith(profileImageUrl: path),
    );
  }

  void recordSoloRun({
    required double distanceKm,
    required int durationSec,
    required String avgPace,
    bool isTierChallenge = false,
    bool tierPassed = false,
  }) {
    final current = state.value ?? createInitialMyPageSummary(_nickname);
    final safeKm = distanceKm < 0 ? 0.0 : distanceKm;
    final updatedSoloKm =
        double.parse((current.soloDistanceKm + safeKm).toStringAsFixed(2));
    final nextPace =
        (avgPace.isNotEmpty && avgPace != "--'--\"") ? avgPace : current.avgPace;

    final newItem = RunRecordItem(
      runId: _nextRunId++,
      date: DateTime.now().toIso8601String().split('T').first,
      distanceKm: double.parse(safeKm.toStringAsFixed(2)),
      avgPace: nextPace,
      durationSeconds: durationSec,
      mode: isTierChallenge ? 'TIER' : 'FREE',
    );

    state = AsyncValue.data(
      MyPageSummary(
        nickname: current.nickname,
        profileImageUrl: current.profileImageUrl,
        soloDistanceKm: updatedSoloKm,
        raidDistanceKm: current.raidDistanceKm,
        attendanceStreak: current.attendanceStreak,
        isCheckedInToday: current.isCheckedInToday,
        totalRaidCount: current.totalRaidCount,
        tier: current.tier,
        avgPace: nextPace,
        recentRuns: [newItem, ...current.recentRuns],
      ),
    );
  }

  void recordRaidResult({
    required String bossName,
    required double myDistanceKm,
    required int durationSec,
    required String paceText,
    required bool isDefeated,
  }) {
    final current = state.value ?? createInitialMyPageSummary(_nickname);
    final safeKm = myDistanceKm < 0 ? 0.0 : myDistanceKm;
    final updatedRaidKm =
        double.parse((current.raidDistanceKm + safeKm).toStringAsFixed(2));
    final updatedRaidCount =
        isDefeated ? current.totalRaidCount + 1 : current.totalRaidCount;
    final nextPace =
        (paceText.isNotEmpty && paceText != "--'--\"") ? paceText : current.avgPace;

    final newItem = RunRecordItem(
      runId: _nextRunId++,
      date: DateTime.now().toIso8601String().split('T').first,
      distanceKm: double.parse(safeKm.toStringAsFixed(2)),
      avgPace: nextPace,
      durationSeconds: durationSec,
      mode: 'FREE',
    );

    state = AsyncValue.data(
      MyPageSummary(
        nickname: current.nickname,
        profileImageUrl: current.profileImageUrl,
        soloDistanceKm: current.soloDistanceKm,
        raidDistanceKm: updatedRaidKm,
        attendanceStreak: current.attendanceStreak,
        isCheckedInToday: current.isCheckedInToday,
        totalRaidCount: updatedRaidCount,
        tier: current.tier,
        avgPace: nextPace,
        recentRuns: [newItem, ...current.recentRuns],
      ),
    );
  }
}