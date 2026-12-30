import 'package:fitness_app/data/auth/auth_providers.dart';
import 'package:fitness_app/features/auth/providers/auth_form_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class AuthScreen extends HookConsumerWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final isSignUp = useState(false);
    
    final authState = ref.watch(authStateProvider);
    final form = ref.watch(authFormProvider);
    final formNotifier = ref.read(authFormProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(isSignUp.value ? 'Sign Up' : 'Sign In'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Auth State Display
            authState.when(
              data: (user) {
                if (user != null) {
                  return Card(
                    color: Colors.green.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.green, size: 48),
                          const SizedBox(height: 8),
                          Text('Welcome, ${user.name}!'),
                          Text('Email: ${user.email}'),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: formNotifier.signOut,
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    ),
                  );
                } else {
                  return const SizedBox.shrink();
                }
              },
              loading: () => const CircularProgressIndicator(),
              error: (_, _) => Column(
                children: [
                  const Text("Couldn't load your profile."),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => ref.invalidate(authStateProvider),
                    child: const Text('Try again'),
                  ),
                  TextButton(
                    onPressed: formNotifier.signOut,
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Show form only if not authenticated
            authState.when(
              data: (user) {
                if (user == null) {
                  return Column(
                    children: [
                      // Email Field
                      TextField(
                        controller: emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 16),
                      
                      // Password Field
                      TextField(
                        controller: passwordController,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          border: OutlineInputBorder(),
                        ),
                        obscureText: true,
                      ),
                      const SizedBox(height: 16),
                      
                      // Error Display
                      if (form.error != null)
                        Card(
                          color: Colors.red.shade100,
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              form.error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      
                      const SizedBox(height: 16),
                      
                      // Auth Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: form.isLoading
                              ? null
                              : () => formNotifier.submit(
                                    email: emailController.text.trim(),
                                    password: passwordController.text.trim(),
                                    isSignUp: isSignUp.value,
                                  ),
                          child: form.isLoading
                              ? const CircularProgressIndicator()
                              : Text(isSignUp.value ? 'Sign Up' : 'Sign In'),
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Toggle Sign Up/In
                      TextButton(
                        onPressed: () {
                          isSignUp.value = !isSignUp.value;
                          formNotifier.clearError();
                        },
                        child: Text(
                          isSignUp.value
                              ? 'Already have an account? Sign In'
                              : 'Don\'t have an account? Sign Up',
                        ),
                      ),
                    ],
                  );
                } else {
                  return const SizedBox.shrink();
                }
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
