import 'package:flutter/material.dart';

import '../../../app_scope.dart';
import '../../../core/config/app_features.dart';
import '../../../core/config/app_info.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/label_above.dart';
import '../../../core/widgets/buttons.dart';
import '../../people/domain/person.dart';
import '../../people/domain/person_name_key.dart';
import '../../security/application/app_lock_controller.dart';
import '../../security/presentation/security_scope.dart';
import '../../security/presentation/security_section.dart';
import '../../settings/presentation/language_picker.dart';
import '../../../l10n/l10n.dart';

/// Onboarding copy in the app's language ([currentL10n] by default, which
/// is English in tests). Kept here so tests and the privacy policy stay in
/// step.
abstract final class OnboardingText {
  static AppLocalizations _l(AppLocalizations? l) => l ?? currentL10n;

  static String get welcomeTitle => welcomeTitleOf();
  static String welcomeTitleOf([AppLocalizations? l]) => _l(l).onboardingWelcomeTitle(AppInfo.name);
  static String get welcomeBody => welcomeBodyOf();
  static String welcomeBodyOf([AppLocalizations? l]) => _l(l).onboardingWelcomeBody;

  static String get privateTitle => privateTitleOf();
  static String privateTitleOf([AppLocalizations? l]) => _l(l).onboardingPrivateTitle;

  /// True for this build: cloud reading exists only when the build enables
  /// it, and even then only per document, after the user chooses it.
  static String get privateBody => privateBodyOf();
  static String privateBodyOf([AppLocalizations? l]) =>
      AppFeatures.cloudReadingAvailable ? _l(l).onboardingPrivateBodyCloud : _l(l).onboardingPrivateBodyLocal;

  static String get adviceTitle => adviceTitleOf();
  static String adviceTitleOf([AppLocalizations? l]) => _l(l).onboardingAdviceTitle;
  static String get adviceBody => adviceBodyOf();
  static String adviceBodyOf([AppLocalizations? l]) => _l(l).onboardingAdviceBody(AppInfo.name);

  static String get setupTitle => setupTitleOf();
  static String setupTitleOf([AppLocalizations? l]) => _l(l).onboardingSetupTitle;
  static String get setupBody => setupBodyOf();
  static String setupBodyOf([AppLocalizations? l]) => _l(l).onboardingSetupBody;
  static String get setupDoneBody => setupDoneBodyOf();
  static String setupDoneBodyOf([AppLocalizations? l]) => _l(l).onboardingSetupDoneBody;
}

/// A person the user added as themselves.
bool isMe(Person p) => p.isMe;

/// First-launch introduction: welcome, privacy, not medical advice, and a
/// short optional setup. Every page can be skipped.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinished});

  /// Called after Skip or Get started.
  final VoidCallback onFinished;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pageCount = 4;

  final _pages = PageController();
  final _name = TextEditingController();
  int _page = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _last => _page == _pageCount - 1;

  void _goTo(int page) => _pages.animateToPage(
        page,
        duration: AppMotion.page,
        curve: AppMotion.enter,
      );

  /// Get started also saves a name that was typed but not yet added.
  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    if (_last && _name.text.trim().isNotEmpty && _addedMe == null) await _addMe();
    widget.onFinished();
  }

  /// Null until checked; true when someone with relation "Me" exists.
  bool? _hasMe;
  Person? _addedMe;
  bool _addingMe = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasMe == null) _checkMe();
  }

  Future<void> _checkMe() async {
    final people = AppScope.of(context).people;
    if (people == null) return;
    try {
      final all = await people.watchAll().first;
      if (mounted) setState(() => _hasMe = all.any(isMe));
    } catch (_) {
      if (mounted) setState(() => _hasMe = true); // don't offer what can't be saved
    }
  }

  Future<void> _addMe() async {
    final people = AppScope.of(context).people;
    if (people == null || _addingMe || _addedMe != null) return;
    setState(() => _addingMe = true);
    try {
      final typed = _name.text.trim();
      // "Me" is the stored relation (isMe); the default name follows the
      // language.
      final me = await people.add(name: typed.isEmpty ? context.l10n.onboardingDefaultMeName : typed, relation: 'Me');
      if (mounted) setState(() => _addedMe = me);
    } on DuplicatePersonNameException {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(context.l10n.peopleDuplicateName)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text(context.l10n.onboardingAddMeFailed)));
      }
    } finally {
      if (mounted) setState(() => _addingMe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final language = AppScope.of(context).language;
    return PopScope(
      // System back goes to the previous page; on the first page it leaves
      // the app as usual.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page > 0) _goTo(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(
                  children: [
                    if (_page > 0)
                      IconButton(
                        tooltip: l.back,
                        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
                        icon: const Icon(AppIcons.arrowBack),
                        onPressed: () => _goTo(_page - 1),
                      )
                    else
                      const SizedBox(width: 48, height: 48),
                    // English | தமிழ் on the first page, before any text
                    // needs reading.
                    if (_page == 0 && language != null)
                      Expanded(child: Center(child: LanguageToggle(settings: language)))
                    else
                      const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
                      onPressed: _finish,
                      child: Text(l.skip),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (p) => setState(() => _page = p),
                  children: [
                    _InfoPage(
                      icon: AppIcons.folderShared,
                      title: OnboardingText.welcomeTitleOf(l),
                      body: OnboardingText.welcomeBodyOf(l),
                    ),
                    _InfoPage(
                      icon: AppIcons.lock,
                      title: OnboardingText.privateTitleOf(l),
                      body: OnboardingText.privateBodyOf(l),
                    ),
                    _InfoPage(
                      icon: AppIcons.medicalInformation,
                      title: OnboardingText.adviceTitleOf(l),
                      body: OnboardingText.adviceBodyOf(l),
                    ),
                    _SetupPage(
                      name: _name,
                      offerMe: _hasMe == false,
                      addedMe: _addedMe,
                      addingMe: _addingMe,
                      onAddMe: _addMe,
                    ),
                  ],
                ),
              ),
              Semantics(
                label: l.onboardingPageOf(_page + 1, _pageCount),
                excludeSemantics: true,
                child: _Dots(count: _pageCount, current: _page),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: PrimaryButton(
                  label: _last ? l.onboardingGetStarted : l.next,
                  loading: _finishing,
                  onPressed: _last ? _finish : () => _goTo(_page + 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({required this.icon, required this.title, required this.children});

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ExcludeSemantics(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(AppTheme.radius),
                ),
                child: Icon(icon, size: 36, color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return _PageBody(
      icon: icon,
      title: title,
      children: [
        Text(body, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.4)),
      ],
    );
  }
}

class _SetupPage extends StatelessWidget {
  const _SetupPage({
    required this.name,
    required this.offerMe,
    required this.addedMe,
    required this.addingMe,
    required this.onAddMe,
  });

  final TextEditingController name;
  final bool offerMe;
  final Person? addedMe;
  final bool addingMe;
  final VoidCallback onAddMe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lock = SecurityScope.maybeOf(context)?.lock;
    final me = addedMe;
    final l = context.l10n;
    return _PageBody(
      icon: AppIcons.personAdd,
      title: OnboardingText.setupTitleOf(l),
      children: [
        Text(
          offerMe || me != null ? OnboardingText.setupBodyOf(l) : OnboardingText.setupDoneBodyOf(l),
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
        ),
        const SizedBox(height: 20),
        if (me != null)
          _Done(text: l.onboardingAdded(me.displayName))
        else if (offerMe) ...[
          LabelAbove(
            top: 0,
            label: l.onboardingNameLabel,
            child: TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(hintText: l.onboardingNameHint),
              onSubmitted: (_) => onAddMe(),
            ),
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: addingMe ? l.onboardingAdding : l.onboardingAddMe,
            icon: AppIcons.personAdd,
            onPressed: addingMe ? null : onAddMe,
          ),
        ],
        if (lock != null) ...[
          const SizedBox(height: 28),
          _LockSetup(controller: lock),
        ],
      ],
    );
  }
}

class _LockSetup extends StatefulWidget {
  const _LockSetup({required this.controller});

  final AppLockController controller;

  @override
  State<_LockSetup> createState() => _LockSetupState();
}

class _LockSetupState extends State<_LockSetup> {
  bool _busy = false;

  Future<void> _turnOn() async {
    setState(() => _busy = true);
    try {
      await turnOnAppLock(context, widget.controller);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (widget.controller.enabled) return _Done(text: context.l10n.onboardingLockOn);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.onboardingLockBody,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: context.l10n.onboardingLockTurnOn,
              icon: AppIcons.lock,
              onPressed: _busy || widget.controller.authenticating ? null : _turnOn,
            ),
          ],
        );
      },
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Row(
        children: [
          const Icon(AppIcons.checkCircle, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    // "Step 2 of 4" in words as well as the dots.
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Text(
            context.l10n.onboardingStepOf(current + 1, count),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(width: 12),
        for (var i = 0; i < count; i++)
          ExcludeSemantics(
            child: AnimatedContainer(
              duration: AppMotion.small,
              curve: AppMotion.enter,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == current ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
      ],
    );
  }
}
