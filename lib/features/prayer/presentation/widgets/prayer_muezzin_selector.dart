import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_palette.dart';
import '../../../../core/services/adhan_service.dart';
import '../../../../core/services/adhan_settings_service.dart';
import 'prayer_voice_catalog.dart';

class PrayerMuezzinSelector extends StatefulWidget {
  final AdhanSettings settings;
  final AdhanService adhanService;
  final ValueChanged<AdhanSettings> onSettingsChanged;

  const PrayerMuezzinSelector({
    super.key,
    required this.settings,
    required this.adhanService,
    required this.onSettingsChanged,
  });

  @override
  State<PrayerMuezzinSelector> createState() => _PrayerMuezzinSelectorState();
}

class _PrayerMuezzinSelectorState extends State<PrayerMuezzinSelector> {
  VoiceOptionItem? _activePlayingVoice;

  bool _isOptionSelected(VoiceOptionItem item) {
    if (item.mode == PrayerNotificationMode.tone) {
      return widget.settings.defaultMode == PrayerNotificationMode.tone;
    }
    if (item.mode == PrayerNotificationMode.announcement) {
      return widget.settings.defaultMode == PrayerNotificationMode.announcement;
    }
    if (item.mode == PrayerNotificationMode.takbeer) {
      return widget.settings.defaultMode == PrayerNotificationMode.takbeer ||
          widget.settings.sound == AdhanSound.takbeer;
    }
    return widget.settings.defaultMode == PrayerNotificationMode.adhan &&
        widget.settings.effectiveMuezzinSound == item.sound;
  }

  void _selectOption(VoiceOptionItem item) {
    HapticFeedback.selectionClick();
    if (item.mode == PrayerNotificationMode.tone) {
      widget.onSettingsChanged(
        widget.settings.copyWith(
          defaultMode: PrayerNotificationMode.tone,
          silentNotifications: false,
        ),
      );
    } else if (item.mode == PrayerNotificationMode.announcement) {
      widget.onSettingsChanged(
        widget.settings.copyWith(
          defaultMode: PrayerNotificationMode.announcement,
          silentNotifications: false,
        ),
      );
    } else if (item.mode == PrayerNotificationMode.takbeer) {
      widget.onSettingsChanged(
        widget.settings.copyWith(
          sound: AdhanSound.takbeer,
          defaultMode: PrayerNotificationMode.takbeer,
          silentNotifications: false,
        ),
      );
    } else {
      widget.onSettingsChanged(
        widget.settings.copyWith(
          sound: item.sound,
          defaultMode: PrayerNotificationMode.adhan,
          silentNotifications: false,
        ),
      );
    }
  }

  Future<void> _togglePreview(VoiceOptionItem item) async {
    HapticFeedback.lightImpact();
    final isPlayingThis =
        widget.adhanService.isPlaying && _activePlayingVoice == item;

    if (isPlayingThis) {
      await widget.adhanService.stop();
      if (mounted) setState(() => _activePlayingVoice = null);
      return;
    }

    if (mounted) setState(() => _activePlayingVoice = item);
    await widget.adhanService.test(
      sound: item.sound ?? AdhanSound.qatami,
      mode: item.mode,
      volume: widget.settings.volume,
      softFadeIn: widget.settings.softFadeIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;

    return StreamBuilder<PlayerState>(
      stream: widget.adhanService.playerStateStream,
      builder: (context, snapshot) {
        final isAudioPlaying = widget.adhanService.isPlaying;
        final currentPlaying = isAudioPlaying ? _activePlayingVoice : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildVolumeCard(palette, textTheme),
            const SizedBox(height: AppSpace.lg),

            _buildSectionHeader(
              palette: palette,
              textTheme: textTheme,
              icon: Icons.spa_rounded,
              title: 'أصوات هادئة وخاشعة (للفجر والسكينة)',
              subtitle:
                  'أصوات متوازنة بتدرج لطيف مريحة للأذن خصوصاً وقت الفجر:',
            ),
            const SizedBox(height: AppSpace.sm),
            ...PrayerVoiceCatalog.softAdhanVoices.map((item) {
              return _buildVoiceCard(
                item: item,
                palette: palette,
                textTheme: textTheme,
                isSelected: _isOptionSelected(item),
                isPlaying: currentPlaying == item,
              );
            }),

            const SizedBox(height: AppSpace.lg),

            _buildSectionHeader(
              palette: palette,
              textTheme: textTheme,
              icon: Icons.mosque_rounded,
              title: 'أذانات الحرمين وكبار المؤذنين',
              subtitle:
                  'الحرم المكي والمسجد النبوي والمسجد الأقصى وكبار القراء:',
            ),
            const SizedBox(height: AppSpace.sm),
            ...PrayerVoiceCatalog.classicAdhanVoices.map((item) {
              return _buildVoiceCard(
                item: item,
                palette: palette,
                textTheme: textTheme,
                isSelected: _isOptionSelected(item),
                isPlaying: currentPlaying == item,
              );
            }),

            const SizedBox(height: AppSpace.lg),

            _buildSectionHeader(
              palette: palette,
              textTheme: textTheme,
              icon: Icons.auto_stories_rounded,
              title: 'تنبيهات قرآنية للصلاة',
              subtitle:
                  'تلاوة آيات بينات من الذكر الحكيم تحث على إقامة الصلاة:',
            ),
            const SizedBox(height: AppSpace.sm),
            ...PrayerVoiceCatalog.quranAyahVoices.map((item) {
              return _buildVoiceCard(
                item: item,
                palette: palette,
                textTheme: textTheme,
                isSelected: _isOptionSelected(item),
                isPlaying: currentPlaying == item,
              );
            }),

            const SizedBox(height: AppSpace.lg),

            _buildSectionHeader(
              palette: palette,
              textTheme: textTheme,
              icon: Icons.notifications_active_outlined,
              title: 'تكبيرات وتنبيهات ناعمة بديلة',
              subtitle: 'خيارات صوتية مختصرة أو نغمة رنين لطيفة عن الأذان الكامل:',
            ),
            const SizedBox(height: AppSpace.sm),
            ...PrayerVoiceCatalog.alternativeVoices.map((item) {
              return _buildVoiceCard(
                item: item,
                palette: palette,
                textTheme: textTheme,
                isSelected: _isOptionSelected(item),
                isPlaying: currentPlaying == item,
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildSectionHeader({
    required AppPalette palette,
    required AppTextTheme textTheme,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: AppIcon.sm, color: palette.primary),
            const SizedBox(width: AppSpace.xs),
            Expanded(
              child: Text(
                title,
                style: textTheme.labelBold.copyWith(color: palette.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xxs),
        Text(
          subtitle,
          style: textTheme.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }

  Widget _buildVolumeCard(
    AppPalette palette,
    AppTextTheme textTheme,
  ) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpace.md),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.volume_up_rounded,
                      size: AppIcon.sm,
                      color: palette.primary,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Flexible(
                      child: Text(
                        'مستوى صوت الأذان والتنبيه',
                        style: textTheme.bodySmallBold.copyWith(
                          color: palette.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpace.sm,
                  vertical: AppSpace.xxs,
                ),
                decoration: BoxDecoration(
                  color: palette.primarySoft,
                  borderRadius: AppRadius.pillRadius,
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '${widget.settings.volume.toInt()}%',
                  style: textTheme.captionBold.copyWith(
                    color: palette.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Row(
            children: [
              Icon(
                Icons.volume_mute_rounded,
                size: AppIcon.sm,
                color: palette.textMuted,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: palette.primary,
                    inactiveTrackColor: palette.border,
                    thumbColor: palette.primary,
                    overlayColor: palette.primarySoft,
                  ),
                  child: Slider(
                    value: widget.settings.volume,
                    min: 0,
                    max: 100,
                    onChanged: (val) {
                      widget.adhanService.setVolume(val);
                      widget.onSettingsChanged(
                        widget.settings.copyWith(volume: val),
                      );
                    },
                  ),
                ),
              ),
              Icon(
                Icons.volume_up_rounded,
                size: AppIcon.sm,
                color: palette.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Divider(color: palette.border, height: 1),
          const SizedBox(height: AppSpace.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.tap),
            child: Row(
              children: [
                Icon(
                  Icons.graphic_eq_rounded,
                  size: AppIcon.sm,
                  color: palette.primary,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'بدء تدريجي ناعم للأذان',
                        style: textTheme.bodySmallBold.copyWith(
                          color: palette.text,
                        ),
                      ),
                      Text(
                        'يرتفع الصوت بلطف دون مفاجأة عند بداية الأذان',
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: widget.settings.softFadeIn,
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    widget.onSettingsChanged(
                      widget.settings.copyWith(softFadeIn: val),
                    );
                  },
                  activeThumbColor: palette.primary,
                  activeTrackColor: palette.primarySoft,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceCard({
    required VoiceOptionItem item,
    required AppPalette palette,
    required AppTextTheme textTheme,
    required bool isSelected,
    required bool isPlaying,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpace.xs),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _selectOption(item),
          borderRadius: AppRadius.mdRadius,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsetsDirectional.all(AppSpace.sm),
            decoration: BoxDecoration(
              color: isSelected ? palette.primarySoft : palette.surfaceRaised,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(
                color: isSelected ? palette.primary : palette.border,
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: isSelected ? palette.primary : palette.textSubtle,
                  size: AppIcon.md,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpace.xs,
                        runSpacing: AppSpace.xxs,
                        children: [
                          Text(
                            item.title,
                            style: (isSelected
                                    ? textTheme.bodyHeavy
                                    : textTheme.bodyBold)
                                .copyWith(
                              color: isSelected
                                  ? palette.onPrimarySoft
                                  : palette.text,
                            ),
                          ),
                          _buildBadgePill(
                            palette: palette,
                            textTheme: textTheme,
                            label: item.tag,
                            icon: item.tagIcon,
                            isSelected: isSelected,
                          ),
                          if (item.durationLabel != null)
                            _buildBadgePill(
                              palette: palette,
                              textTheme: textTheme,
                              label: item.durationLabel!,
                              isSelected: false,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        item.subtitle,
                        style: textTheme.caption.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                IconButton(
                  tooltip: isPlaying ? 'إيقاف الاستماع' : 'استماع للصوت',
                  constraints: const BoxConstraints(
                    minWidth: AppSize.tap,
                    minHeight: AppSize.tap,
                  ),
                  icon: Container(
                    padding: const EdgeInsetsDirectional.all(AppSpace.sm),
                    decoration: BoxDecoration(
                      color: isPlaying ? palette.primary : palette.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPlaying
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                      color: isPlaying ? palette.onPrimary : palette.primary,
                      size: AppIcon.sm,
                    ),
                  ),
                  onPressed: () => _togglePreview(item),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBadgePill({
    required AppPalette palette,
    required AppTextTheme textTheme,
    required String label,
    IconData? icon,
    required bool isSelected,
  }) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpace.xs,
        vertical: AppSpace.xxs,
      ),
      decoration: BoxDecoration(
        color: isSelected
            ? palette.primary.withValues(alpha: 0.15)
            : palette.surfaceMuted,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(
          color: isSelected ? palette.primary : palette.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: AppIcon.xs,
              color: isSelected ? palette.primary : palette.textMuted,
            ),
            const SizedBox(width: AppSpace.xxs),
          ],
          Text(
            label,
            style: textTheme.captionBold.copyWith(
              color: isSelected ? palette.primary : palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
