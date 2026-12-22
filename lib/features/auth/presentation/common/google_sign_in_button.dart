import 'package:denuanime/features/auth/domain/cubits/auth_cubit.dart';
import 'package:denuanime/features/auth/domain/cubits/auth_state.dart';
import 'package:denuanime/utils/core/async_value.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Google button shared by Sign In and Register. The screen's own
/// BlocListener shows any error.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  static const _label = 'Continue with Google';

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      buildWhen: (p, c) => p.submission != c.submission,
      builder: (context, state) {
        final isLoading = state.submission is AsyncLoading;

        // One screen-reader node: name, button role and enabled state.
        return MergeSemantics(
          child: Semantics(
            button: true,
            enabled: !isLoading,
            label: _label,
            child: Tooltip(
              message: _label,
              excludeFromSemantics: true,
              child: Opacity(
                opacity: isLoading && !state.isGoogleLoading ? .5 : 1,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: isLoading
                          ? null
                          : () {
                              //remove softinput keyboard
                              FocusScope.of(context).unfocus();
                              context.read<AuthCubit>().signInWithGoogle();
                            },
                      child: Center(
                        child: state.isGoogleLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Image.asset(
                                'assets/icons/ic_google.png',
                                width: 28,
                                height: 28,
                                excludeFromSemantics: true,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
