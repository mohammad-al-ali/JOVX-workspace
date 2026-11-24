class JovxAd {
  final String decisionId;
  final String campaignId;
  final String creativeId;
  final String placementCode;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String videoUrl;
  final int videoDurationSeconds;
  final String ctaLabel;
  final String destinationType;
  final String destinationId;
  final String offerText;
  final String disclaimer;
  final String rewardProvider;
  final int rewardPoints;
  final int? rewardTargetCompletions;
  final int rewardCompletedCount;
  final String advertiserName;

  const JovxAd({
    required this.decisionId,
    required this.campaignId,
    required this.creativeId,
    required this.placementCode,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.videoUrl,
    required this.videoDurationSeconds,
    required this.ctaLabel,
    required this.destinationType,
    required this.destinationId,
    required this.offerText,
    required this.disclaimer,
    required this.rewardProvider,
    required this.rewardPoints,
    required this.rewardTargetCompletions,
    required this.rewardCompletedCount,
    required this.advertiserName,
  });

  bool get isRewardedVideo =>
      placementCode == 'rewarded_watch' &&
      rewardProvider == 'local' &&
      rewardPoints > 0 &&
      videoUrl.isNotEmpty &&
      videoDurationSeconds >= 5;

  factory JovxAd.fromJson(Map<String, dynamic> json) => JovxAd(
        decisionId: (json['decision_id'] ?? '').toString(),
        campaignId: (json['campaign_id'] ?? '').toString(),
        creativeId: (json['creative_id'] ?? '').toString(),
        placementCode: (json['placement_code'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        imageUrl: (json['image_url'] ?? '').toString(),
        videoUrl: (json['video_url'] ?? '').toString(),
        videoDurationSeconds: (json['video_duration_seconds'] as num?)?.toInt() ??
            int.tryParse((json['video_duration_seconds'] ?? '').toString()) ?? 0,
        ctaLabel: (json['cta_label'] ?? '').toString(),
        destinationType: (json['destination_type'] ?? '').toString(),
        destinationId: (json['destination_id'] ?? '').toString(),
        offerText: (json['offer_text'] ?? '').toString(),
        disclaimer: (json['disclaimer'] ?? '').toString(),
        rewardProvider: (json['reward_provider'] ?? 'none').toString(),
        rewardPoints: (json['reward_points'] as num?)?.toInt() ??
            int.tryParse((json['reward_points'] ?? '').toString()) ?? 0,
        rewardTargetCompletions: json['reward_target_completions'] == null
            ? null
            : (json['reward_target_completions'] as num?)?.toInt() ??
                int.tryParse(json['reward_target_completions'].toString()),
        rewardCompletedCount: (json['reward_completed_count'] as num?)?.toInt() ??
            int.tryParse((json['reward_completed_count'] ?? '').toString()) ?? 0,
        advertiserName: (json['advertiser_name'] ?? '').toString(),
      );
}

class RewardedAdStart {
  final String viewId;
  final int rewardPoints;
  final int durationSeconds;
  final bool alreadyRewarded;
  const RewardedAdStart({required this.viewId,required this.rewardPoints,required this.durationSeconds,required this.alreadyRewarded});
  factory RewardedAdStart.fromJson(Map<String,dynamic> json)=>RewardedAdStart(
    viewId:(json['view_id']??'').toString(),
    rewardPoints:(json['reward_points'] as num?)?.toInt()??0,
    durationSeconds:(json['duration_seconds'] as num?)?.toInt()??0,
    alreadyRewarded:json['already_rewarded']==true,
  );
}

class RewardedAdCompletion {
  final int pointsAwarded;
  final int balance;
  final bool alreadyRewarded;
  const RewardedAdCompletion({required this.pointsAwarded,required this.balance,required this.alreadyRewarded});
  factory RewardedAdCompletion.fromJson(Map<String,dynamic> json)=>RewardedAdCompletion(
    pointsAwarded:(json['points_awarded'] as num?)?.toInt()??0,
    balance:(json['balance'] as num?)?.toInt()??0,
    alreadyRewarded:json['already_rewarded']==true,
  );
}

class AdOfferRequest {
  final String id;
  final String requestCode;
  final String status;
  final DateTime? createdAt;
  const AdOfferRequest({required this.id,required this.requestCode,required this.status,this.createdAt});
  factory AdOfferRequest.fromJson(Map<String,dynamic> json)=>AdOfferRequest(id:(json['id']??'').toString(),requestCode:(json['request_code']??'').toString(),status:(json['status']??'').toString(),createdAt:DateTime.tryParse((json['created_at']??'').toString()));
}
