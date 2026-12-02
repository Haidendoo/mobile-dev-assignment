import 'ui_feedback.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/account_repository.dart';
import '../viewmodels/account_view_model.dart';
import 'figma_scene.dart';

class ProfileEmailForm extends StatefulWidget {
  const ProfileEmailForm({
    super.key,
    required this.mode,
    required this.model,
    required this.onVerified,
    required this.onCancel,
  });

  final EmailMode mode;
  final AccountViewModel model;
  final VoidCallback onVerified, onCancel;

  @override
  State<ProfileEmailForm> createState() => _ProfileEmailFormState();
}

class _ProfileEmailFormState extends State<ProfileEmailForm> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  late final bool _restoring;

  @override
  void initState() {
    super.initState();
    _restoring = widget.model.operation != null;
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    FocusScope.of(context).unfocus();
    if (await widget.model.verify(_email.text, _code.text) && mounted) {
      widget.onVerified();
    }
  }

  Future<void> _send({bool resend = false}) async {
    FocusScope.of(context).unfocus();
    if (resend) _code.clear();
    await widget.model.send(widget.mode, _email.text, resend: resend);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.model,
    builder: (context, _) {
      final vm = widget.model;
      final linking = widget.mode == EmailMode.link;
      final pending = vm.operation?.mode == widget.mode;
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: FigmaScene(
              scene: linking ? '13-1325' : '13-1361',
              onAction: (_) {},
              hidden: linking
                  ? const {
                      '13:1328',
                      '13:1329',
                      '13:1330',
                      '13:1337',
                      '13:1339',
                      '13:1341',
                    }
                  : const {
                      '13:1364',
                      '13:1365',
                      '13:1366',
                      '13:1373',
                      '13:1375',
                      '13:1377',
                    },
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Material(
                  color: const Color(0xff172c23),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xff52715b)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          linking ? 'Link email' : 'Sign in',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          linking
                              ? 'Link an email to recover your online account.'
                              : 'Signing in can switch your online account. Saved games stay on this device. Pending scores stay with their original account.',
                        ),
                        if (pending)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _restoring
                                  ? 'Enter the original email address and its code.'
                                  : 'Check your email for a six-digit code.',
                            ),
                          ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _email,
                          enabled: !vm.busy,
                          readOnly:
                              pending && _email.text.isNotEmpty && !_restoring,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email address',
                          ),
                        ),
                        if (pending)
                          TextField(
                            controller: _code,
                            enabled: !vm.busy,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Six-digit email code',
                            ),
                            onSubmitted: (_) => _verify(),
                          ),
                        if (vm.error case final error?)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(error),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            FilledButton(
                              onPressed: UiFeedback.wrap(
                                context,
                                vm.busy
                                    ? null
                                    : pending
                                    ? _verify
                                    : _send,
                              ),
                              child: Text(
                                vm.busy
                                    ? 'Please wait…'
                                    : pending
                                    ? 'Verify code'
                                    : 'Send code',
                              ),
                            ),
                            if (pending)
                              TextButton(
                                onPressed: UiFeedback.wrap(
                                  context,
                                  vm.busy ? null : () => _send(resend: true),
                                ),
                                child: const Text('Resend code'),
                              ),
                            TextButton(
                              onPressed: UiFeedback.wrap(
                                context,
                                vm.busy ? null : widget.onCancel,
                              ),
                              child: const Text('Cancel'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
