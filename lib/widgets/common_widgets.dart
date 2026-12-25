import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../core/theme.dart';

/// Persistent top banner rendered on EVERY screen per requirement #1.
class DisclaimerBanner extends StatelessWidget {
  final bool isArabic;
  const DisclaimerBanner({super.key, this.isArabic = true});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.bannerBgDark : AppColors.bannerBgLight,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: (isDark ? AppColors.bannerFgDark : AppColors.secondary).withValues(alpha: 0.45),
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.info_outline,
              size: 16,
              color: isDark ? AppColors.bannerFgDark : AppColors.bannerFgLight,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                isArabic ? AppConstants.disclaimerBannerAr : AppConstants.disclaimerBannerEn,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.bannerFgDark : AppColors.bannerFgLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color statusColor(SectionStatus status) {
  switch (status) {
    case SectionStatus.missingRequired:
      return AppColors.statusMissing;
    case SectionStatus.optionalEmpty:
      return AppColors.statusOptional;
    case SectionStatus.complete:
      return AppColors.statusComplete;
    case SectionStatus.needsReview:
      return AppColors.statusReview;
  }
}

String statusLabel(SectionStatus status, bool isAr) {
  switch (status) {
    case SectionStatus.missingRequired:
      return isAr ? 'إجباري ناقص' : 'Required missing';
    case SectionStatus.optionalEmpty:
      return isAr ? 'اختياري' : 'Optional';
    case SectionStatus.complete:
      return isAr ? 'مكتمل' : 'Complete';
    case SectionStatus.needsReview:
      return isAr ? 'للمراجعة' : 'Needs review';
  }
}

class StatusDot extends StatelessWidget {
  final SectionStatus status;
  final double size;
  const StatusDot({super.key, required this.status, this.size = 11});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: statusColor(status),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: statusColor(status).withValues(alpha: 0.35),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}

class SectionHeaderCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final SectionStatus? status;
  final bool isAr;
  final Widget? trailing;

  const SectionHeaderCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.status,
    this.isAr = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary.withValues(alpha: 0.12),
            cs.secondary.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12.5, color: Theme.of(context).textTheme.bodySmall?.color)),
                if (status != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusDot(status: status!),
                      const SizedBox(width: 6),
                      Text(
                        statusLabel(status!, isAr),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: statusColor(status!),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class SimulationDisclaimerNote extends StatelessWidget {
  final bool isAr;
  const SimulationDisclaimerNote({super.key, this.isAr = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: AppColors.statusReview.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.statusReview.withValues(alpha: 0.25)),
      ),
      child: Text(
        isAr ? AppConstants.simulationDisclaimerAr : AppConstants.simulationDisclaimerEn,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.statusReview,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
