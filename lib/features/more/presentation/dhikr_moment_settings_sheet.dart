import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/services/dhikr_moment_service.dart';
import '../../../shared/widgets/app_snackbar.dart';
import 'widgets/dhikr_appearance_section.dart';
import 'widgets/dhikr_content_option_tile.dart';
import 'widgets/dhikr_live_preview_card.dart';
import 'widgets/dhikr_schedule_section.dart';

class DhikrMomentSettingsSheet {
  static Future<void> show(BuildContext context) async {
    final settings = await DhikrMomentService.load();
    final shownToday = await DhikrMomentService.getShownTodayCount();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _DhikrMomentSettingsForm(
        initialSettings: settings,
        initialShownToday: shownToday,
      ),
    );
  }
}

class _DhikrMomentSettingsForm extends StatefulWidget {
  final DhikrMomentSettings initialSettings;
  final int initialShownToday;

  const _DhikrMomentSettingsForm({
    required this.initialSettings,
    required this.initialShownToday,
  });

  @override
  State<_DhikrMomentSettingsForm> createState() =>
      _DhikrMomentSettingsFormState();
}

class _DhikrMomentSettingsFormState extends State<_DhikrMomentSettingsForm>
    with WidgetsBindingObserver {
  late DhikrMomentSettings _settings = widget.initialSettings;
  late int _shownToday = widget.initialShownToday;
  bool _overlayPermission = false;
  bool _checkingPermission = true;
  bool _waitingForSettings = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshOverlayPermission());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_waitingForSettings) {
        unawaited(_completeOverlayPermissionRequest());
      } else if (DhikrMomentService.supportsFloatingOverlay) {
        unawaited(_refreshOverlayPermission());
      }
      unawaited(_refreshShownToday());
    }
  }

  Future<void> _refreshShownToday() async {
    final count = await DhikrMomentService.getShownTodayCount();
    if (!mounted) return;
    setState(() => _shownToday = count);
  }

  Future<void> _refreshOverlayPermission() async {
    final allowed = await DhikrMomentService.hasOverlayPermission();
    if (!mounted) return;
    setState(() {
      _overlayPermission = allowed;
      _checkingPermission = false;
    });
  }

  Future<void> _onEnabledChanged(bool enabled) async {
    if (_saving || _waitingForSettings) return;
    if (enabled &&
        DhikrMomentService.supportsFloatingOverlay &&
        !_overlayPermission) {
      _showMessage('فعّل إذن الظهور فوق التطبيقات لإظهار بطاقة الذكر.');
      await _requestFloatingOverlay();
      return;
    }
    await _saveEnabled(enabled);
  }

  Future<void> _requestFloatingOverlay() async {
    if (_saving || _waitingForSettings) return;
    setState(() => _waitingForSettings = true);
    final opened = await DhikrMomentService.requestOverlayPermission();
    if (!opened && mounted && _waitingForSettings) {
      setState(() => _waitingForSettings = false);
      _showMessage('تعذر فتح إعداد إذن الظهور فوق التطبيقات.');
    }
  }

  Future<void> _completeOverlayPermissionRequest() async {
    final allowed = await DhikrMomentService.hasOverlayPermission();
    if (!mounted) return;
    setState(() {
      _waitingForSettings = false;
      _overlayPermission = allowed;
    });
    if (allowed) {
      await _saveEnabled(true);
    } else {
      _showMessage(
        'سيستمر إرسال لحظة الذكر كإشعارات عادية دون ظهور فوق التطبيقات.',
      );
      if (_settings.enabled) {
        await _saveEnabled(true);
      }
    }
  }

  Future<void> _saveEnabled(bool enabled) async {
    final updated = _settings.copyWith(enabled: enabled);
    setState(() {
      _settings = updated;
      _saving = true;
    });
    var ready = false;
    try {
      ready = await DhikrMomentService.save(updated);
    } catch (_) {
      ready = false;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (!ready) _settings = _settings.copyWith(enabled: !enabled);
    });
    if (!ready) {
      try {
        await DhikrMomentService.save(updated.copyWith(enabled: false));
      } catch (_) {}
      if (!mounted) return;
      _showMessage(
        enabled
            ? 'تعذر تفعيل لحظة الذكر. تحقق من الإذن والوقت المحدد.'
            : 'تعذر إيقاف لحظة الذكر. حاول مرة أخرى.',
      );
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    AppSnackbar.info(context, message);
  }

  Future<void> _pickWindowTime(bool isStart) async {
    final rawMinutes = isStart ? _settings.startMinutes : _settings.endMinutes;
    final safeMinutes = rawMinutes % 1440;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: safeMinutes ~/ 60,
        minute: safeMinutes % 60,
      ),
    );
    if (picked == null || !mounted) return;
    final value = picked.hour * 60 + picked.minute;
    setState(() {
      if (isStart) {
        _settings = _settings.copyWith(startMinutes: value);
      } else {
        // Picking 12:00 AM as end of day when start is 0:00 means full 24h day.
        final adjustedEnd = value == 0 && _settings.startMinutes == 0
            ? 1440
            : value;
        _settings = _settings.copyWith(endMinutes: adjustedEnd);
      }
    });
  }

  Future<void> _saveSettings() async {
    if (_settings.windowSpanMinutes <= 0) {
      _showMessage('اختر وقت انتهاء مختلفاً عن وقت البدء.');
      return;
    }
    setState(() => _saving = true);
    var ready = false;
    try {
      ready = await DhikrMomentService.save(_settings);
    } catch (_) {
      ready = false;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
    if (ready) {
      AppSnackbar.success(context, 'تم حفظ إعدادات لحظة الذكر ومظهرها.');
    } else if (mounted) {
      _showMessage(
        'حُفظت الإعدادات، لكن تعذر تفعيل التذكيرات. تحقق من الأذونات.',
      );
    }
  }

  Future<void> _testDhikrMoment() async {
    DhikrMomentService.rotate(_settings.content);
    if (mounted) setState(() {});

    if (DhikrMomentService.supportsFloatingOverlay) {
      if (!await DhikrMomentService.hasOverlayPermission()) {
        _showMessage('يتطلب عرض البطاقة العائمة إذن الظهور فوق التطبيقات.');
        return;
      }
      final currentItem = DhikrMomentService.cardItemNotifier.value;
      final shown = await DhikrMomentService.showOverlayTest(
        categoryLabel: currentItem.categoryLabel,
        text: currentItem.text,
        meaning: currentItem.meaning,
        style: _settings.style,
      );
      if (shown && mounted) {
        _showMessage('تم إظهار بطاقة الذكر بمظهرك الحالي');
      }
    } else {
      _showMessage('تم تحديث الذكر التالي في المعاينة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final colors = Theme.of(context).colorScheme;
    final currentItem = DhikrMomentService.cardItemNotifier.value;
    final helperText = _checkingPermission
        ? 'جارٍ التحقق من الإذن...'
        : DhikrMomentService.supportsFloatingOverlay
        ? _waitingForSettings
              ? 'افتح إذن الظهور فوق التطبيقات ثم عُد إلى هنا'
              : !_overlayPermission
              ? 'يعمل كإشعارات مجدولة؛ يمكنك تفعيل البطاقة العائمة اختيارياً'
              : 'تظهر بعددها المحدد بدقة وتنسق كما تختار'
        : 'على iPhone تصل كتذكيرات مجدولة (بحد أقصى 8 يومياً لحفظ تنبيهات الصلاة).';

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.lg,
            AppSpace.sm,
            AppSpace.lg,
            AppSpace.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: AppSize.headerBadge,
                    height: AppSize.headerBadge,
                    decoration: BoxDecoration(
                      color: palette.primarySoft,
                      borderRadius: AppRadius.mdRadius,
                    ),
                    child: Icon(
                      Icons.spa_rounded,
                      color: palette.onPrimarySoft,
                      size: AppIcon.md,
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'لحظة ذكر',
                          style: text.titleSmall.copyWith(
                            color: palette.text,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          helperText,
                          style: text.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _settings.enabled,
                    onChanged:
                        _checkingPermission || _saving || _waitingForSettings
                        ? null
                        : _onEnabledChanged,
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.sm),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.28,
                ),
                child: SingleChildScrollView(
                  child: DhikrLivePreviewCard(
                    item: currentItem,
                    style: _settings.style,
                    onTestOverlay: _testDhikrMoment,
                    onShuffleSample: () {
                      DhikrMomentService.rotate(_settings.content);
                      setState(() {});
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ماذا تريد أن يظهر؟',
                        style: text.titleSmall.copyWith(
                          color: palette.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Text(
                        'اختر نوعاً واحداً أو اترك المحتوى متنوعاً تلقائياً.',
                        style: text.bodySmall.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                      _buildContentOptions(colors),
                      const SizedBox(height: AppSpace.lg),
                      Divider(height: 1, color: palette.border),
                      const SizedBox(height: AppSpace.lg),
                      DhikrScheduleSection(
                        settings: _settings,
                        shownToday: _shownToday,
                        onChanged: (updated) =>
                            setState(() => _settings = updated),
                        onPickTime: _pickWindowTime,
                      ),
                      const SizedBox(height: AppSpace.lg),
                      Divider(height: 1, color: palette.border),
                      const SizedBox(height: AppSpace.lg),
                      DhikrAppearanceSection(
                        style: _settings.style,
                        onChanged: (nextStyle) => setState(
                          () => _settings = _settings.copyWith(style: nextStyle),
                        ),
                      ),
                      if (DhikrMomentService.supportsFloatingOverlay &&
                          !_overlayPermission) ...[
                        const SizedBox(height: AppSpace.md),
                        OutlinedButton.icon(
                          onPressed: _waitingForSettings
                              ? null
                              : _requestFloatingOverlay,
                          icon: const Icon(Icons.layers_rounded),
                          label: const Text(
                            'تفعيل البطاقة العائمة فوق التطبيقات',
                          ),
                        ),
                      ],
                      if (!DhikrMomentService.supportsFloatingOverlay) ...[
                        const SizedBox(height: AppSpace.md),
                        Text(
                          'ستصل التذكيرات حسب أوقاتك المختارة (بحد أقصى ${DhikrMomentService.iosMaxScheduledNotifications} تنبيهات يومياً على iPhone).',
                          style: text.bodySmall.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpace.md),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              FilledButton.icon(
                onPressed: _saving || _waitingForSettings
                    ? null
                    : _saveSettings,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: AppIcon.sm,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text('حفظ لحظة الذكر'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentOptions(ColorScheme colors) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - AppSpace.sm) / 2;
        return Wrap(
          spacing: AppSpace.sm,
          runSpacing: AppSpace.sm,
          children: [
            for (final option in DhikrMomentContent.values)
              SizedBox(
                width: itemWidth,
                child: DhikrContentOptionTile(
                  icon: _iconFor(option),
                  label: _labelFor(option),
                  selected: _settings.content == option,
                  onTap: () {
                    DhikrMomentService.rotate(option);
                    setState(
                      () => _settings = _settings.copyWith(content: option),
                    );
                  },
                  colors: colors,
                ),
              ),
          ],
        );
      },
    );
  }

  static IconData _iconFor(DhikrMomentContent content) => switch (content) {
    DhikrMomentContent.names => Icons.auto_awesome_rounded,
    DhikrMomentContent.adhkar => Icons.favorite_rounded,
    DhikrMomentContent.duas => Icons.volunteer_activism_rounded,
    DhikrMomentContent.quran => Icons.menu_book_rounded,
    DhikrMomentContent.hadith => Icons.format_quote_rounded,
    DhikrMomentContent.mixed => Icons.shuffle_rounded,
  };

  static String _labelFor(DhikrMomentContent content) => switch (content) {
    DhikrMomentContent.mixed => 'متنوع تلقائياً',
    DhikrMomentContent.adhkar => 'الأذكار',
    DhikrMomentContent.names => 'أسماء الله',
    DhikrMomentContent.duas => 'أدعية',
    DhikrMomentContent.quran => 'آيات قرآنية',
    DhikrMomentContent.hadith => 'من السنة',
  };
}
