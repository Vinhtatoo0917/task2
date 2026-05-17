import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:task2/providers/auth_provider.dart';
import 'home_page.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    AppAuthProvider authProvider = Provider.of<AppAuthProvider>(context);
    switch (authProvider.status) {
      case Status.authenticateError:
        debugPrint("Login error");
        break;
      case Status.authenticateCanceled:
        debugPrint("Login canceled");
        break;
      case Status.authenticated:
        debugPrint("Login success");
        break;
      default:
        break;
    }
    return Scaffold(
        appBar: AppBar(
          title: const Text("Firebase Chat Login"),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Welcome to Chat App",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  bool isSuccess = await authProvider.handleSignIn();
                  if (isSuccess && context.mounted) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const HomePage()),
                    );
                  }
                },
                child: const Text("Sign in with Google"),
              ),
            ],
          ),
        ));
  }
}
