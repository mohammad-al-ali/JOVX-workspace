import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_providers.dart';
import '../domain/card_claim_repository.dart';

/// [CardClaimRepository] on the Spring API (`POST /api/v1/member/card-state` and
/// `/member/claim`, both public).
/// It stores nothing: the claim does not sign the member in.
final class ApiCardClaimRepository implements CardClaimRepository {
  ApiCardClaimRepository({spring.JovxApi? api}) : _injectedApi = api;

  final spring.JovxApi? _injectedApi;

  spring.JovxApi get _api => _injectedApi ?? appContainer.read(jovxApiProvider);

  @override
  Future<CardState> state({required String cardCode}) async {
    final spring.CardStateView view;
    try {
      view = await _api.memberCardSignInController.cardState(body: spring.CardStateRequest(cardCode: cardCode));
    } on DioException catch (error) {
      throw _failure(spring.ApiFailure.from(error));
    }
    return switch (view.state) {
      spring.CardStateViewState.new2 => CardState.fresh,
      spring.CardStateViewState.activated => CardState.activated,
      spring.CardStateViewState.suspended => CardState.suspended,
      spring.CardStateViewState.unknown => CardState.unknown,
      // A state this version does not know: say so instead of guessing a screen.
      _ => throw const CardClaimFailure(CardClaimProblem.unknown),
    };
  }

  @override
  Future<CardClaimResult> claim({required String cardCode, required String phone, required String pin}) async {
    final spring.ClaimResult result;
    try {
      result = await _api.memberController.claim(
        body: spring.ClaimRequest(cardCode: cardCode, phone: phone, pin: pin),
      );
    } on DioException catch (error) {
      throw _failure(spring.ApiFailure.from(error));
    }
    final code = result.recoveryCode?.trim() ?? '';
    return CardClaimResult(recoveryCode: code.isEmpty ? null : code);
  }

  /// The server's error code decides; the status only covers an answer without a known code.
  static CardClaimFailure _failure(spring.ApiFailure failure) {
    if (failure.isNetwork) return const CardClaimFailure(CardClaimProblem.network);
    return switch (failure.code) {
      'CARD_CLAIM_REJECTED' => const CardClaimFailure(CardClaimProblem.rejected),
      'INVALID_REQUEST' => const CardClaimFailure(CardClaimProblem.invalidRequest),
      'PIN_TOO_WEAK' => const CardClaimFailure(CardClaimProblem.weakPin),
      'CARD_SUSPENDED' => const CardClaimFailure(CardClaimProblem.suspended),
      'ACCOUNT_ALREADY_CLAIMED' => const CardClaimFailure(CardClaimProblem.alreadyClaimed),
      'REQUEST_TOO_LARGE' => const CardClaimFailure(CardClaimProblem.tooLarge),
      'RATE_LIMITED' => CardClaimFailure(CardClaimProblem.rateLimited, retryAfter: failure.retryAfter),
      _ => switch (failure.status) {
          413 => const CardClaimFailure(CardClaimProblem.tooLarge),
          429 => CardClaimFailure(CardClaimProblem.rateLimited, retryAfter: failure.retryAfter),
          _ => const CardClaimFailure(CardClaimProblem.unknown),
        },
    };
  }
}
