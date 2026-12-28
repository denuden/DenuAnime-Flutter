import 'package:denuanime/features/auth/data/request/sign_in_request.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_state.dart';
import 'package:denuanime/features/auth/presentation/common/background.dart';
import 'package:denuanime/features/auth/presentation/common/google_sign_in_button.dart';
import 'package:denuanime/features/auth/presentation/views/register_view.dart';
import 'package:denuanime/features/common/presentation/legal_links.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  //? variable ============
  final _formKey = GlobalKey<FormState>();
  final _emailKey = GlobalKey<FormFieldState<String>>();
  bool obscureText = true;
  late TextEditingController _email;
  late TextEditingController _password;
  IconData passwordIcon = Icons.password;

  //? functions ==============
  @override
  void initState() {
    _email = TextEditingController();
    _password = TextEditingController();

    passwordListener();
    super.initState();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void passwordListener() {
    _password.addListener(() {
      setState(() {});
    });
  }

  Future<void> _submit() async {
    // Runs every field's validator and shows erro  rs under the fields.
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    //remove softinput keyboard
    FocusScope.of(context).unfocus();

    final cubit = context.read<AuthCubit>();

    await cubit.signInWithEmail(
      SignInRequest(email: _email.text, password: _password.text),
    );
  }

  // the shared loading state would otherwise spin on "Sign in"
  bool _isSendingReset = false;

  // uses the email typed above, so there is no extra page
  Future<void> _forgotPassword() async {
    if (!(_emailKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSendingReset = true);
    final isSent = await context.read<AuthCubit>().sendPasswordReset(
      _email.text,
    );
    if (!mounted) return;
    setState(() => _isSendingReset = false);
    if (!isSent) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            "If this email has an account, we sent it a link to reset the password. Check your spam folder too.",
          ),
        ),
      );
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return "Please enter your email.";
    }
    if (!email.contains('@') || !email.contains('.')) {
      return "That email address doesn't look right.";
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return "Please enter your password.";
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: BlocListener<AuthCubit, AuthState>(
        listenWhen: (previous, current) =>
            previous.submission != current.submission,
        listener: (context, state) {
          final submission = state.submission;
          if (submission is AsyncFailure) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(submission.message)));
          }
        },
        //? Form + _formKey: lets _submit validate all fields at once.
        child: Form(
          key: _formKey,
          //? AutofillGroup: tells the password manager these fields
          //? belong together, so it can fill both and offer to save.
          child: AutofillGroup(
            child: Background(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  //*Contents of background card
                  const Text(
                    "Sign In",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    "Manage your favorite animes",
                    style: TextStyle(fontWeight: FontWeight.w400),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 24),

                  TextFormField(
                    key: _emailKey,
                    controller: _email,
                    decoration: const InputDecoration(labelText: "Email"),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    validator: _validateEmail,
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _password,
                    keyboardType: .visiblePassword,
                    decoration: InputDecoration(
                      labelText: "Password",
                      suffixIcon: IconButton(
                        tooltip: obscureText
                            ? 'Show password'
                            : 'Hide password',
                        onPressed: () {
                          setState(() {
                            obscureText = !obscureText;
                          });
                        },
                        icon: Icon(
                          obscureText ? Icons.visibility_off : Icons.visibility,
                        ),
                      ),
                    ),
                    obscureText: obscureText,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: _validatePassword,
                    onFieldSubmitted: (_) {
                      _submit();
                    },
                  ),

                  const SizedBox(height: 24),

                  BlocBuilder<AuthCubit, AuthState>(
                    buildWhen: (p, c) => p.submission != c.submission,
                    builder: (context, state) {
                      final isLoading = state.submission is AsyncLoading;

                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _submit,
                          child:
                              isLoading &&
                                  !state.isGoogleLoading &&
                                  !_isSendingReset
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "Sign in",
                                  style: TextStyle(fontSize: 18),
                                ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  //* tappable now
                  TextButton(
                    onPressed: _isSendingReset ? null : _forgotPassword,
                    child: Text(
                      _isSendingReset ? "Sending link..." : "Forgot password?",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .6),
                      ),
                    ),
                  ),

                  // guests come here without passing the landing page
                  TextButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<RegisterView>(
                        builder: (_) => const RegisterView(),
                      ),
                    ),
                    child: const Text("Create account"),
                  ),

                  //*======= social login
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          thickness: 0.5,
                          color: Colors.white.withValues(alpha: .15),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 180),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            "or continue with",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: .5),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          thickness: 0.5,
                          color: Colors.white.withValues(alpha: .15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // SizedBox(
                      //   width: 64,
                      //   height: 64,
                      //   child: Card(
                      //     child: Center(
                      //       //* same size for every icon
                      //       child: Image.asset(
                      //         'assets/icons/ic_facebook.png',
                      //         width: 28,
                      //         height: 28,
                      //       ),
                      //     ),
                      //   ),
                      // ),
                      GoogleSignInButton(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const LegalLinks(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
