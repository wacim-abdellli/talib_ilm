import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_ui.dart';
import 'shamela_text_highlighter.dart';

/// Interactive self-testing and memorization view for students of Islamic mutun.
/// Allows concealing and revealing lines, bayts, or paragraphs to test recall.
class MutnMemorizationView extends StatefulWidget {
  final String content;
  final String fontFamily;
  final double fontSizeDelta;
  final double lineHeight;
  final ShamelaAccentColor accentColor;
  final ShamelaReaderSurface surface;

  const MutnMemorizationView({
    super.key,
    required this.content,
    required this.fontFamily,
    required this.fontSizeDelta,
    required this.lineHeight,
    this.accentColor = ShamelaAccentColor.emerald,
    this.surface = ShamelaReaderSurface.normal,
  });

  @override
  State<MutnMemorizationView> createState() => _MutnMemorizationViewState();
}

class _MutnMemorizationViewState extends State<MutnMemorizationView> {
  final Set<int> _revealed = <int>{};

  late List<String> _paragraphs;

  @override
  void initState() {
    super.initState();
    _computeParagraphs();
  }

  @override
  void didUpdateWidget(MutnMemorizationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) {
      _computeParagraphs();
    }
  }

  void _computeParagraphs() {
    _paragraphs = widget.content
        .split('\n')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
  }

  void _revealAll() {
    HapticFeedback.selectionClick();
    setState(() {
      _revealed.addAll(List.generate(_paragraphs.length, (i) => i));
    });
  }

  void _hideAll() {
    HapticFeedback.selectionClick();
    setState(() {
      _revealed.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = context.text;
    final isEffectiveDark = widget.surface.isEffectiveDark(palette.isDark);
    final surfaceTokens = ReaderSurfaceColors.getTokens(
      widget.surface,
      isDark: isEffectiveDark,
    );
    final accent = ReaderAccentColors.getTokens(
      widget.accentColor,
      isDark: isEffectiveDark,
    );
    final list = _paragraphs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Helper pill
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          decoration: BoxDecoration(
            color: surfaceTokens.surfaceRaised,
            borderRadius: AppRadius.smRadius,
            border: Border.all(color: surfaceTokens.border, width: 1),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xxs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.touch_app_outlined,
                    size: AppIcon.sm,
                    color: accent.primary,
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Flexible(
                    child: Text(
                      'اضغط على أي فقرة لكشفها أو إخفائها لاختبار حفظك',
                      style: textTheme.caption.copyWith(
                        color: surfaceTokens.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: AppSpace.xs,
                children: [
                  TextButton(
                    onPressed: _revealAll,
                    child: Text(
                      'كشف الكل',
                      style: textTheme.caption.copyWith(color: accent.primary),
                    ),
                  ),
                  TextButton(
                    onPressed: _hideAll,
                    child: Text(
                      'إخفاء الكل',
                      style: textTheme.caption.copyWith(
                        color: surfaceTokens.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpace.md),

        // Interactive cards
        ...List.generate(list.length, (index) {
          final p = list[index];
          final isRevealed = _revealed.contains(index);
          final words = p.split(' ');
          final cue = words.isNotEmpty ? words.first : '...';

          return Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpace.md),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isRevealed) {
                    _revealed.remove(index);
                  } else {
                    _revealed.add(index);
                  }
                });
              },
              borderRadius: AppRadius.mdRadius,
              child: AnimatedContainer(
                duration: AppMotion.base,
                padding: const EdgeInsetsDirectional.all(AppSpace.md),
                decoration: BoxDecoration(
                  color: isRevealed
                      ? surfaceTokens.surfaceRaised
                      : surfaceTokens.bg,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(
                    color: isRevealed ? accent.primary : surfaceTokens.border,
                    width: isRevealed ? 1.5 : 1,
                  ),
                ),
                child: isRevealed
                    ? Text.rich(
                        ShamelaTextHighlighter.buildSpans(
                          text: p,
                          palette: palette,
                          textTheme: textTheme,
                          fontSizeDelta: widget.fontSizeDelta,
                          fontFamily: widget.fontFamily,
                          lineHeight: widget.lineHeight,
                          accentColor: widget.accentColor,
                          surface: widget.surface,
                        ),
                        textAlign: TextAlign.start,
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSpace.sm,
                                vertical: AppSpace.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: accent.soft,
                                borderRadius: AppRadius.smRadius,
                              ),
                              child: Text(
                                'مفتاح: $cue ...',
                                style: textTheme.caption.copyWith(
                                  color: accent.onSoft,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: widget.fontFamily,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Icon(
                            Icons.visibility_rounded,
                            size: AppIcon.sm,
                            color: surfaceTokens.textMuted,
                          ),
                        ],
                      ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
