import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Descriptor for a searchable icon/emoji preset.
class EmojiItem {
  final String emoji;
  final String keywords;

  const EmojiItem(this.emoji, this.keywords);
}

/// Rich, categorized preset icons and emojis mapped with search keywords.
const Map<String, List<EmojiItem>> kCategorizedEmojiCatalog = {
  'Fitness, Gym & Sports': [
    EmojiItem('🏋️', 'weightlifting gym workout dumbbell weights strength barbell fitness training'),
    EmojiItem('🏃', 'running runner jog cardio sprint athletics marathon race'),
    EmojiItem('🚴', 'cycling bike bicycle ride cardio spin triathlon'),
    EmojiItem('🏊', 'swimming pool swim water laps cardio'),
    EmojiItem('🧘', 'yoga meditate meditation stretch flexibility zen pose'),
    EmojiItem('🚶', 'walking walk steps stroll steps hike pace'),
    EmojiItem('🧗', 'climbing bouldering rock wall adventure climb'),
    EmojiItem('🥊', 'boxing punch gloves spar fight combat ring'),
    EmojiItem('⚽', 'football soccer ball match game goal sport'),
    EmojiItem('🏀', 'basketball hoop dribble dunk court nba ball'),
    EmojiItem('🎾', 'tennis racket ball court match deuce serve'),
    EmojiItem('🥋', 'martial arts judo karate taekwondo bjj belt gi'),
    EmojiItem('🤸', 'gymnastics cartwheel tumble agility stretch calisthenics'),
    EmojiItem('🏸', 'badminton shuttlecock racket court rally game'),
    EmojiItem('🏓', 'table tennis ping pong paddle ball rally'),
    EmojiItem('🛹', 'skate skateboard skatepark street grind deck'),
    EmojiItem('⛷️', 'ski skiing snow winter slope mountain poles'),
    EmojiItem('🏆', 'trophy cup champion win gold victory award contest'),
    EmojiItem('🥇', 'medal gold first winner 1st champion rank award'),
    EmojiItem('🎯', 'target bullseye aim darts archery focus precision'),
  ],
  'Food, Meals & Nutrition': [
    EmojiItem('🥗', 'salad greens bowl vegetable healthy diet fiber raw nutrition vegan vegetarian'),
    EmojiItem('🥩', 'meat steak beef protein carnivore iron nutrition dinner bbq'),
    EmojiItem('🍗', 'chicken poultry meat protein drumstick fried dinner meal'),
    EmojiItem('🍳', 'egg fried breakfast cook protein pan skillet sunny'),
    EmojiItem('🥑', 'avocado keto fat healthy guac green fruit superfood'),
    EmojiItem('🍎', 'apple fruit red healthy snack vitamins nutrition food orchard'),
    EmojiItem('🍌', 'banana fruit potassium snack energy peel yellow'),
    EmojiItem('🍇', 'grapes fruit berries snack vineyard wine purple sweet'),
    EmojiItem('🍉', 'watermelon fruit summer juicy sweet slice melon'),
    EmojiItem('🥦', 'broccoli vegetable greens healthy diet iron vitamin'),
    EmojiItem('🥕', 'carrot vegetable beta carotene root orange healthy crunch'),
    EmojiItem('🍞', 'bread toast loaf carb bakery gluten wheat sandwich slice'),
    EmojiItem('🥪', 'sandwich lunch bread deli sub wrap meal bite'),
    EmojiItem('🍕', 'pizza cheese slice italian takeout cheat meal fast food'),
    EmojiItem('🍚', 'rice grain carb bowl asian steam nutrition white jasmine'),
    EmojiItem('🍲', 'soup stew pot hot broth noodle meal comfort'),
    EmojiItem('☕', 'coffee cafe caffeine espresso latte morning brew drink cup'),
    EmojiItem('🍵', 'tea green matcha herbal hot drink cup herbal healthy'),
    EmojiItem('💧', 'water hydration drink liquid drop fluid thirst clean bottle'),
    EmojiItem('🥛', 'milk dairy calcium drink glass whey nutrition shake'),
    EmojiItem('🍫', 'chocolate dessert candy sweet treat dark cocoa bar'),
    EmojiItem('🍪', 'cookie biscuit sweet snack bake treat chocolate chip'),
  ],
  'Health, Medical & Wellness': [
    EmojiItem('❤️', 'heart pulse cardio love health vital bpm beat rate'),
    EmojiItem('🩺', 'stethoscope doctor medical clinic hospital physician exam nurse'),
    EmojiItem('💊', 'pill medicine vitamin supplement medication capsule tablet pharmacy dose'),
    EmojiItem('🩸', 'blood drop lab test glucose pressure donor hemoglobin circulation'),
    EmojiItem('🧬', 'dna gene genetics genome biology science test lab sequence'),
    EmojiItem('🌡️', 'thermometer temperature fever sickness check clinic warm mercury'),
    EmojiItem('🩹', 'bandage band-aid wound heal cut injury patch recovery first aid'),
    EmojiItem('🧠', 'brain mind mental focus memory neurology think thought psychology'),
    EmojiItem('👁️', 'eye vision check sight optometry look lens view pupil'),
    EmojiItem('🦷', 'tooth dental dentist teeth hygiene brush floss smile clinic'),
    EmojiItem('💤', 'sleep rest nap bed zzz dream tired recovery bedtime quiet'),
    EmojiItem('🔋', 'battery energy charged level power stamina recharge fresh'),
  ],
  'Productivity, Study & Work': [
    EmojiItem('📚', 'books study reading education learn library pages textbook literature'),
    EmojiItem('💻', 'laptop computer code tech coding programming work software screen device'),
    EmojiItem('📝', 'note memo write document paper pen journal notes log diary checklist'),
    EmojiItem('⏱️', 'stopwatch timer clock speed interval countdown laps duration pomodoro'),
    EmojiItem('⏰', 'alarm clock wake morning alert schedule chime tick time'),
    EmojiItem('📊', 'chart analytics graph statistics report metrics dashboard bars performance'),
    EmojiItem('📈', 'chart upward trend growth profit progress increase rise analytics'),
    EmojiItem('📉', 'chart downward decrease drop loss reduction decline trend'),
    EmojiItem('📅', 'calendar date schedule day plan month event appointment deadline'),
    EmojiItem('📌', 'pin pushpin pinboard tack reminder bookmark mark important notice'),
    EmojiItem('✉️', 'envelope email mail message letter inbox contact send communication'),
    EmojiItem('💡', 'light bulb idea insight inspiration creativity smart think invent innovation'),
    EmojiItem('💼', 'briefcase work career job business office profession meeting legal corporate'),
    EmojiItem('🔍', 'search search magnifier zoom look find query inspect examine research'),
    EmojiItem('🚀', 'rocket launch startup boost speed progress fast fly ship explore'),
    EmojiItem('🎓', 'graduation cap academy degree student university college school scholar'),
    EmojiItem('⚙️', 'gear settings tools configure options mechanics process preferences engine'),
    EmojiItem('🔨', 'hammer tool build construction repair craft maintenance fix hardware'),
  ],
  'Finance, Money & Commerce': [
    EmojiItem('💰', 'money bag cash wealth currency dollar rich income savings funds treasure'),
    EmojiItem('💳', 'credit card payment money bank debit purchase swipe checkout plastic visa'),
    EmojiItem('💵', 'dollar banknote paper money cash currency bills salary payment usd'),
    EmojiItem('🪙', 'coin money currency cents change token metallic bronze gold silver'),
    EmojiItem('🧾', 'receipt bill invoice purchase expense checkout accounting audit paper tax'),
    EmojiItem('🛒', 'shopping cart store market grocery retail purchase buy order basket checkout'),
    EmojiItem('🏦', 'bank building finance investment deposit loan institutional capital funds'),
    EmojiItem('🏷️', 'tag price label discount sale retail offer brand name category'),
    EmojiItem('💎', 'diamond gem luxury rich wealth precious valuable jewel crystal ring'),
    EmojiItem('💸', 'flying money cash spend expenses outflow inflation drain paying transfer'),
    EmojiItem('👛', 'purse wallet coin pouch budget personal finance funds cash'),
  ],
  'Lifestyle, Travel & Transport': [
    EmojiItem('🚗', 'car vehicle auto drive travel commute road transportation trip sedan'),
    EmojiItem('✈️', 'airplane flight travel vacation trip airport fly journey overseas transit'),
    EmojiItem('🚆', 'train subway rail transit commute locomotive railway travel track'),
    EmojiItem('🚌', 'bus coach transit public transport commute travel school route'),
    EmojiItem('🏠', 'house home residence living domestic room family place abode building'),
    EmojiItem('🌿', 'herb leaf plant nature green eco organic growth botanical fresh flora'),
    EmojiItem('🌱', 'seedling sprout plant grow fresh new nature spring garden nurture'),
    EmojiItem('☀️', 'sun sunshine bright day weather warm morning clear sunny daylight'),
    EmojiItem('🌙', 'moon crescent night evening bedtime lunar dark shadow sleep sky'),
    EmojiItem('⭐', 'star rating favorite night space glow gold astronomy reward badge'),
    EmojiItem('🐶', 'dog puppy pet animal canine domestic companion bark walk vet'),
    EmojiItem('🐱', 'cat kitten pet animal feline domestic meow claw companion purr'),
    EmojiItem('🧹', 'broom sweep clean chore tidy housekeeping brush dust sanitary floor'),
    EmojiItem('🚿', 'shower bath clean water hygiene bathroom wash spray refresh tub'),
    EmojiItem('🎮', 'game controller gaming play console joystick entertainment playstation xbox'),
    EmojiItem('🎵', 'music note song melody audio sound tune playlist concert listen track'),
    EmojiItem('🎨', 'palette art paint draw color design creative brush canvas sketch'),
    EmojiItem('📸', 'camera photo photography shot picture lens capture memory snapshot portrait'),
  ],
};

/// A shared, comprehensive icon and emoji picker modal bottom sheet with keyword search,
/// direct keyboard emoji addition, and no clipboard pasting.
class IconPickerModal extends StatefulWidget {
  /// The initially selected icon / emoji.
  final String initialIcon;

  /// Callback when an icon is selected and confirmed.
  final ValueChanged<String> onSelected;

  /// Modal title (defaults to `'Select Icon'`).
  final String title;

  /// Accent color for selection indicators.
  final Color? accentColor;

  const IconPickerModal({
    super.key,
    required this.initialIcon,
    required this.onSelected,
    this.title = 'Select Icon',
    this.accentColor,
  });

  /// Displays the icon picker modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String initialIcon,
    required ValueChanged<String> onSelected,
    String title = 'Select Icon',
    Color? accentColor,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();

    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(styles?.radiusLarge ?? 28.0),
        ),
      ),
      builder: (ctx) => IconPickerModal(
        initialIcon: initialIcon,
        onSelected: onSelected,
        title: title,
        accentColor: accentColor,
      ),
    );
  }

  /// Validates whether [str] is a single emoji grapheme cluster without alphabetic or numeric characters.
  static bool isSingleEmoji(String str) {
    final trimmed = str.trim();
    if (trimmed.isEmpty) return false;
    // Disallow alphabetic letters or numeric digits from any language
    if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(trimmed)) {
      return false;
    }
    // Must be a single grapheme cluster
    return trimmed.characters.length == 1;
  }

  @override
  State<IconPickerModal> createState() => _IconPickerModalState();
}

class _IconPickerModalState extends State<IconPickerModal> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customEmojiController = TextEditingController();
  final FocusNode _customEmojiFocusNode = FocusNode();
  late String _selectedIcon;
  bool _isEnteringEmoji = false;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _selectedIcon = widget.initialIcon;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customEmojiController.dispose();
    _customEmojiFocusNode.dispose();
    super.dispose();
  }

  void _selectAndClose(String emoji) {
    widget.onSelected(emoji);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final styles = theme.extension<AppStyles>();
    final accent = widget.accentColor ?? colorScheme.primary;

    final viewInsets = MediaQuery.of(context).viewInsets;
    final isKeyboardOpen = viewInsets.bottom > 0;
    final screenHeight = MediaQuery.of(context).size.height;
    final maxSheetHeight = isKeyboardOpen
        ? (screenHeight - viewInsets.bottom - (MediaQuery.of(context).padding.top + 20)).clamp(320.0, screenHeight)
        : screenHeight * 0.85;

    final query = _searchController.text.trim().toLowerCase();

    // Filter items across all categories
    final matchingCategories = <String, List<EmojiItem>>{};
    int totalMatches = 0;

    for (final entry in kCategorizedEmojiCatalog.entries) {
      final matches = entry.value.where((item) {
        if (query.isEmpty) return true;
        return item.emoji.contains(query) ||
            item.keywords.toLowerCase().contains(query) ||
            entry.key.toLowerCase().contains(query);
      }).toList();

      if (matches.isNotEmpty) {
        matchingCategories[entry.key] = matches;
        totalMatches += matches.length;
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              styles?.spacingMedium ?? 16.0,
              styles?.spacingSmall ?? 12.0,
              styles?.spacingMedium ?? 16.0,
              styles?.spacingMedium ?? 16.0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(_selectedIcon, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: colorScheme.onSurfaceVariant),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Search Bar + Keyboard Emoji Action Row
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 42,
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search icons & emojis...',
                            hintStyle: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            suffixIcon: query.isNotEmpty
                                ? GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _searchController.clear();
                                      });
                                    },
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                            filled: true,
                            fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: accent,
                                width: 1.5,
                              ),
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        backgroundColor: _isEnteringEmoji
                            ? accent.withValues(alpha: 0.2)
                            : colorScheme.surfaceContainerHighest,
                        foregroundColor: _isEnteringEmoji ? accent : colorScheme.onSurface,
                      ),
                      icon: const Icon(Icons.add_reaction_outlined, size: 18),
                      label: const Text('+ Add emoji', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        setState(() {
                          _isEnteringEmoji = true;
                          _inputError = null;
                        });
                        Future.microtask(() {
                          _customEmojiFocusNode.requestFocus();
                        });
                      },
                    ),
                  ],
                ),

                // Keyboard Emoji Entry Field (Strict: only keyboard emojis, no paste option)
                if (_isEnteringEmoji) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.keyboard_outlined, size: 16, color: accent),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Type an emoji from your keyboard:',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isEnteringEmoji = false;
                                  _customEmojiController.clear();
                                  _inputError = null;
                                });
                              },
                              child: Icon(Icons.close_rounded, size: 16, color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 44,
                          child: TextField(
                            controller: _customEmojiController,
                            focusNode: _customEmojiFocusNode,
                            autofocus: true,
                            enableInteractiveSelection: false, // Disallows paste menu
                            inputFormatters: [
                              // Disallow alphabetic, numeric, and standard ASCII symbol pasting
                              FilteringTextInputFormatter.deny(RegExp(r'[\p{L}\p{N}]', unicode: true)),
                            ],
                            decoration: InputDecoration(
                              hintText: 'Tap an emoji on keyboard...',
                              hintStyle: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
                              errorText: _inputError,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              filled: true,
                              fillColor: colorScheme.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(color: colorScheme.outlineVariant),
                              ),
                            ),
                            onChanged: (val) {
                              final trimmed = val.trim();
                              if (trimmed.isEmpty) {
                                setState(() => _inputError = null);
                                return;
                              }
                              if (IconPickerModal.isSingleEmoji(trimmed)) {
                                // Upon entering an emoji, it should be selected and icon selection window should close
                                _selectAndClose(trimmed);
                              } else {
                                setState(() {
                                  _inputError = 'Only a single emoji is allowed';
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Scrollable Icon List
                Expanded(
                  child: matchingCategories.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.search_off_rounded, size: 36, color: colorScheme.onSurfaceVariant),
                                const SizedBox(height: 8),
                                Text(
                                  'No icons matching "$query"',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView(
                          padding: EdgeInsets.zero,
                          children: [
                            if (query.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  '$totalMatches matching icons',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ...matchingCategories.entries.map((entry) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                                    child: Text(
                                      entry.key,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: accent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: entry.value.map((item) {
                                      final isSelected = _selectedIcon == item.emoji;
                                      return InkWell(
                                        borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                        onTap: () => _selectAndClose(item.emoji),
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? accent.withValues(alpha: 0.25)
                                                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                                            borderRadius: BorderRadius.circular(styles?.radiusSmall ?? 12.0),
                                            border: isSelected
                                                ? Border.all(color: accent, width: 2)
                                                : Border.all(
                                                    color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                                                  ),
                                          ),
                                          child: Center(
                                            child: Text(item.emoji, style: const TextStyle(fontSize: 20)),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 10),
                                ],
                              );
                            }),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
