import 'package:flutter/material.dart';

import '../client_preferences.dart';
import '../controller_profile.dart';
import '../l10n/app_strings.dart';
import '../orientation_controller.dart';
import '../theme/padlink_theme.dart';
import 'test_pad_page.dart';

class ProfileManagerPage extends StatefulWidget {
  const ProfileManagerPage({
    super.key,
    required this.preferences,
    required this.initialProfiles,
  });

  final ClientPreferences preferences;
  final ControllerProfileLibrary initialProfiles;

  @override
  State<ProfileManagerPage> createState() => _ProfileManagerPageState();
}

class _ProfileManagerPageState extends State<ProfileManagerPage> {
  late ControllerProfileLibrary _profiles;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    OrientationController.applyPairingMode();
    _profiles = widget.initialProfiles;
  }

  Future<void> _apply(ControllerProfileLibrary next) async {
    if (identical(next, _profiles)) return;
    setState(() {
      _profiles = next;
      _saving = true;
    });
    try {
      await widget.preferences.saveControllerProfiles(next);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editProfile({ControllerProfile? profile}) async {
    final strings = AppStringsScope.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AppStringsScope(
        strings: strings,
        child: _ProfileNameDialog(
          initialName: profile?.name ?? '',
          editing: profile != null,
        ),
      ),
    );
    if (name == null) return;

    final next = profile == null
        ? _profiles.create(
            id: 'profile-${DateTime.now().microsecondsSinceEpoch}',
            name: name,
          )
        : _profiles.rename(profile.id, name);
    if (identical(next, _profiles)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.uniqueNameWarning)),
        );
      }
      return;
    }
    await _apply(next);
  }

  Future<void> _delete(ControllerProfile profile) async {
    final strings = AppStringsScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteProfileTitle),
        content: Text(strings.deleteProfileBody(profile.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.keep),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: PadLinkColors.ledDanger,
              foregroundColor: PadLinkColors.textPrimary,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) await _apply(_profiles.remove(profile.id));
  }

  Future<void> _testProfile(ControllerProfile profile) async {
    final strings = AppStringsScope.of(context);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppStringsScope(
          strings: strings,
          child: ControllerTestPadPage(profile: profile),
        ),
      ),
    );
  }

  Future<void> _configure(ControllerProfile profile) async {
    final strings = AppStringsScope.of(context);
    var settings = profile.sticks;
    var controllerType = profile.controllerType;
    final result = await showModalBottomSheet<_ProfileSettingsResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PadLinkColors.bgSurface,
      builder: (sheetContext) => AppStringsScope(
        strings: strings,
        child: StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 14),
                  Text(
                    profile.name,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: PadLinkColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    strings.settingsSheetSubtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: PadLinkColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.controllerStyleLabel.toUpperCase(),
                    style: PadLinkTypography.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: PadLinkColors.textMuted,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<ControllerType>(
                    segments: [
                      ButtonSegment(
                        value: ControllerType.x360,
                        label: Text(strings.controllerTypeX360),
                        icon: const HardwareLedDot(
                          color: PadLinkColors.ledX360,
                          size: 7,
                        ),
                      ),
                      ButtonSegment(
                        value: ControllerType.ds4,
                        label: Text(strings.controllerTypeDs4),
                        icon: const HardwareLedDot(
                          color: PadLinkColors.ledDs4,
                          size: 7,
                        ),
                      ),
                    ],
                    selected: {controllerType},
                    onSelectionChanged: (selection) => setSheetState(
                      () => controllerType = selection.first,
                    ),
                  ),
                  const SizedBox(height: 18),
                  HardwarePanel(
                    color: PadLinkColors.bgRecessed,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                    child: Column(
                      children: [
                        _SettingSlider(
                          label: strings.deadZoneLabel,
                          valueLabel: '${(settings.deadZone * 100).round()}%',
                          value: settings.deadZone,
                          min: 0,
                          max: .30,
                          divisions: 15,
                          onChanged: (value) => setSheetState(
                            () => settings = ControllerStickSettings(
                              deadZone: value,
                              sensitivity: settings.sensitivity,
                              digitalTriggers: settings.digitalTriggers,
                            ),
                          ),
                        ),
                        const Divider(
                          height: 16,
                          color: PadLinkColors.borderSubtle,
                        ),
                        _SettingSlider(
                          label: strings.sensitivityLabel,
                          valueLabel:
                              '${settings.sensitivity.toStringAsFixed(1)}×',
                          value: settings.sensitivity,
                          min: .5,
                          max: 1.5,
                          divisions: 10,
                          onChanged: (value) => setSheetState(
                            () => settings = ControllerStickSettings(
                              deadZone: settings.deadZone,
                              sensitivity: value,
                              digitalTriggers: settings.digitalTriggers,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: PadLinkColors.bgRecessed,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: PadLinkColors.borderSubtle),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          strings.digitalTriggersTitle(
                            controllerType == ControllerType.ds4,
                          ),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: PadLinkColors.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          strings.digitalTriggersSubtitle,
                          style: const TextStyle(
                            fontSize: 12,
                            color: PadLinkColors.textSecondary,
                          ),
                        ),
                        value: settings.digitalTriggers,
                        onChanged: (value) => setSheetState(
                          () => settings = ControllerStickSettings(
                            deadZone: settings.deadZone,
                            sensitivity: settings.sensitivity,
                            digitalTriggers: value,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: padLinkPrimaryButtonStyle(),
                    onPressed: () => Navigator.pop(
                      context,
                      _ProfileSettingsResult(
                        sticks: settings,
                        controllerType: controllerType,
                      ),
                    ),
                    child: Text(strings.saveSettings),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result != null) {
      var next = _profiles.updateStickSettings(profile.id, result.sticks);
      next = next.updateControllerType(profile.id, result.controllerType);
      await _apply(next);
    }
  }

  Future<void> _configureButtons(ControllerProfile profile) async {
    final strings = AppStringsScope.of(context);
    var mapping = profile.buttons;
    final type = profile.controllerType;
    final result = await showModalBottomSheet<ControllerButtonMapping>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PadLinkColors.bgSurface,
      builder: (sheetContext) => AppStringsScope(
        strings: strings,
        child: StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .88,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  const _SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${profile.name} (${type.label})',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PadLinkColors.textPrimary,
                                ),
                              ),
                              Text(
                                strings.buttonMappingSubtitle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: PadLinkColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => setSheetState(
                            () => mapping = ControllerButtonMapping.identity,
                          ),
                          child: Text(strings.reset),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: ControllerButtonMapping.slots.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final slot = ControllerButtonMapping.slots[index];
                        final action = mapping.actionFor(slot);
                        final slotDisplay = type.slotLabel(slot);
                        return HardwarePanel(
                          color: PadLinkColors.bgRecessed,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          radius: 10,
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: PadLinkColors.bgElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: PadLinkColors.borderStrong,
                                  ),
                                ),
                                child: Text(
                                  slotDisplay,
                                  style: PadLinkTypography.mono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  strings.positionLabel(slotDisplay),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: PadLinkColors.textPrimary,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: PadLinkColors.bgSurface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: PadLinkColors.borderStrong,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: action.id,
                                    dropdownColor: PadLinkColors.bgElevated,
                                    iconEnabledColor: PadLinkColors.accent,
                                    style: PadLinkTypography.mono(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    onChanged: (value) {
                                      if (value != null) {
                                        setSheetState(
                                          () => mapping = mapping.remap(
                                            slot,
                                            value,
                                          ),
                                        );
                                      }
                                    },
                                    items: [
                                      for (final option
                                          in ControllerButtonAction.all)
                                        DropdownMenuItem(
                                          value: option.id,
                                          child: Text(
                                            type.actionLabel(option.id),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: FilledButton(
                      style: padLinkPrimaryButtonStyle(),
                      onPressed: () => Navigator.pop(context, mapping),
                      child: Text(strings.saveMapping),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result != null) {
      await _apply(_profiles.updateButtonMapping(profile.id, result));
    }
  }

  Future<void> _configureLayout(ControllerProfile profile) async {
    final strings = AppStringsScope.of(context);
    var layout = profile.layout;
    final result = await showModalBottomSheet<ControllerLayoutSettings>(
      context: context,
      isScrollControlled: true,
      backgroundColor: PadLinkColors.bgSurface,
      builder: (sheetContext) => AppStringsScope(
        strings: strings,
        child: StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(context).height * .88,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  const _SheetHandle(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: PadLinkColors.textPrimary,
                                ),
                              ),
                              Text(
                                strings.layoutSheetSubtitle,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: PadLinkColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => setSheetState(
                            () => layout = ControllerLayoutSettings.defaults,
                          ),
                          child: Text(strings.reset),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      buildDefaultDragHandles: false,
                      itemCount: layout.order.length,
                      onReorderItem: (oldIndex, newIndex) => setSheetState(
                        () => layout = layout.reorder(oldIndex, newIndex),
                      ),
                      itemBuilder: (context, index) {
                        final zone = layout.order[index];
                        final width = layout.widthFor(zone);
                        return Padding(
                          key: ValueKey(zone),
                          padding: const EdgeInsets.only(bottom: 8),
                          child: HardwarePanel(
                            color: PadLinkColors.bgRecessed,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            radius: 10,
                            child: Row(
                              children: [
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: Icon(
                                      Icons.drag_indicator_rounded,
                                      color: PadLinkColors.textMuted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              strings.zoneName(zone),
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w600,
                                                color:
                                                    PadLinkColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          HardwareBadge(
                                            label: '$width / 10',
                                            color: PadLinkColors.accentHover,
                                            borderColor: PadLinkColors.accent
                                                .withValues(alpha: 0.45),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            strings.narrowLabel,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: PadLinkColors.textMuted,
                                            ),
                                          ),
                                          Expanded(
                                            child: Slider(
                                              value: width.toDouble(),
                                              min: 2,
                                              max: 4,
                                              divisions: 2,
                                              label: '$width',
                                              onChanged: (value) =>
                                                  setSheetState(
                                                    () => layout = layout
                                                        .resize(
                                                          zone,
                                                          value.round(),
                                                        ),
                                                  ),
                                            ),
                                          ),
                                          Text(
                                            strings.wideLabel,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: PadLinkColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: FilledButton(
                      style: padLinkPrimaryButtonStyle(),
                      onPressed: () => Navigator.pop(context, layout),
                      child: Text(strings.saveLayout),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (result != null) {
      await _apply(_profiles.updateLayout(profile.id, result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_profiles);
      },
      child: Scaffold(
        backgroundColor: PadLinkColors.bgBase,
        appBar: AppBar(
          title: Text(strings.profilesTitle),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: PadLinkColors.borderSubtle),
          ),
          actions: [
            IconButton(
              tooltip: strings.testSelectedProfileTooltip,
              onPressed: () => _testProfile(_profiles.selected),
              icon: const Icon(Icons.gamepad_outlined),
            ),
            IconButton(
              tooltip: strings.newProfile,
              onPressed: _saving ? null : () => _editProfile(),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _saving ? null : () => _editProfile(),
          icon: const Icon(Icons.add_rounded),
          label: Text(
            strings.newProfile,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 14),
              child: Text(
                strings.profilesIntro,
                style: const TextStyle(
                  fontSize: 13,
                  color: PadLinkColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ),
            IgnorePointer(
              ignoring: _saving,
              child: RadioGroup<String>(
                groupValue: _profiles.selected.id,
                onChanged: (id) {
                  if (id != null) _apply(_profiles.select(id));
                },
                child: Column(
                  children: [
                    for (final profile in _profiles.profiles) ...[
                      _ProfileCard(
                        profile: profile,
                        selected: profile.id == _profiles.selected.id,
                        strings: strings,
                        onAction: (action) {
                          if (action == 'test') _testProfile(profile);
                          if (action == 'settings') _configure(profile);
                          if (action == 'mapping') _configureButtons(profile);
                          if (action == 'layout') _configureLayout(profile);
                          if (action == 'rename') {
                            _editProfile(profile: profile);
                          }
                          if (action == 'delete') _delete(profile);
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.selected,
    required this.strings,
    required this.onAction,
  });

  final ControllerProfile profile;
  final bool selected;
  final AppStrings strings;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    final isDs4 = profile.controllerType == ControllerType.ds4;
    final ledColor = isDs4 ? PadLinkColors.ledDs4 : PadLinkColors.ledX360;
    final typeShort = isDs4
        ? strings.controllerTypeDs4Short
        : strings.controllerTypeX360Short;
    final deadzonePct = (profile.sticks.deadZone * 100).round();
    final sens = profile.sticks.sensitivity.toStringAsFixed(1);
    final triggerLabel = profile.sticks.digitalTriggers
        ? strings.digitalShort
        : strings.analogShort;

    return Material(
      color: selected ? PadLinkColors.bgElevated : PadLinkColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? PadLinkColors.accent : PadLinkColors.borderSubtle,
          width: selected ? 1.4 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: RadioListTile<String>(
        value: profile.id,
        activeColor: PadLinkColors.accent,
        contentPadding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
        title: Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              profile.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: PadLinkColors.textPrimary,
              ),
            ),
            HardwareBadge(
              label: typeShort,
              ledColor: ledColor,
              color: PadLinkColors.textPrimary,
              borderColor: ledColor.withValues(alpha: 0.45),
            ),
            HardwareBadge(label: 'DZ $deadzonePct%'),
            HardwareBadge(label: '${sens}x'),
            HardwareBadge(label: triggerLabel.toUpperCase()),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            profile.buttons.localizedSummary(
              profile.controllerType,
              defaultLabel: strings.defaultButtonMapping,
            ),
            style: const TextStyle(
              fontSize: 12,
              color: PadLinkColors.textSecondary,
            ),
          ),
        ),
        secondary: PopupMenuButton<String>(
          icon: const Icon(
            Icons.more_vert_rounded,
            color: PadLinkColors.textSecondary,
          ),
          onSelected: onAction,
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'test',
              child: Text(strings.menuTestController),
            ),
            PopupMenuItem(
              value: 'settings',
              child: Text(strings.menuSettings),
            ),
            PopupMenuItem(
              value: 'mapping',
              child: Text(strings.menuMapping),
            ),
            PopupMenuItem(
              value: 'layout',
              child: Text(strings.menuLayout),
            ),
            if (profile.id != ControllerProfile.defaultId) ...[
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'rename',
                child: Text(strings.menuRename),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  strings.menuDelete,
                  style: const TextStyle(color: PadLinkColors.ledDanger),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: PadLinkColors.borderStrong,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

class _SettingSlider extends StatelessWidget {
  const _SettingSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: PadLinkColors.textPrimary,
            ),
          ),
          const Spacer(),
          Text(
            valueLabel,
            style: PadLinkTypography.mono(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: PadLinkColors.accentHover,
            ),
          ),
        ],
      ),
      Slider(
        value: value,
        min: min,
        max: max,
        divisions: divisions,
        label: valueLabel,
        onChanged: onChanged,
      ),
    ],
  );
}

class _ProfileNameDialog extends StatefulWidget {
  const _ProfileNameDialog({required this.initialName, required this.editing});

  final String initialName;
  final bool editing;

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<_ProfileNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStringsScope.of(context);
    return AlertDialog(
      title: Text(widget.editing ? strings.renameProfile : strings.newProfile),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 24,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: strings.profileNameLabel,
          hintText: strings.profileNameHint,
        ),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: PadLinkColors.accent,
            foregroundColor: PadLinkColors.bgRecessed,
          ),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(widget.editing ? strings.save : strings.create),
        ),
      ],
    );
  }
}

class _ProfileSettingsResult {
  const _ProfileSettingsResult({
    required this.sticks,
    required this.controllerType,
  });

  final ControllerStickSettings sticks;
  final ControllerType controllerType;
}
