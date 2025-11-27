import 'dart:convert'; // For jsonEncode
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mercantil_trivia/datasources/userDataSource.dart';
import 'package:mercantil_trivia/models/userDataModel.dart';
import 'package:shared_preferences/shared_preferences.dart';


class LoginView extends StatefulWidget {
  const LoginView({super.key});

  static const name = "login-view";

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cedulaController = TextEditingController();
  
  bool _isLoading = false;

  // Helper to save session and navigate
  Future<void> _saveAndRedirect(User user) async {
    final prefs = await SharedPreferences.getInstance();
    
    final userMap = {
      'id': user.id?.toHexString(),
      'name': user.name,
      'cedula': user.cedula,
      'score': user.score,
      
      // ✅ FIX: Map the 'CompletedQuiz' object to a JSON-friendly Map
      'completed_quizzes': user.completedQuizzes.map((item) {
        return {
          'quiz_id': item.quizId.toHexString(), // Convert ObjectId to String
          'is_correct': item.isCorrect,
          'timestamp': item.timestamp.toIso8601String(),
        };
      }).toList(), 
    };

    String userJson = jsonEncode(userMap); 
    await prefs.setString('user_session', userJson);

    print("✅ DEBUG: Session saved for ${user.name} (Score: ${user.score})");

    if (!mounted) return;
    context.go('/trivia-menu');
  }

  // Action for "Comenzar experiencia" (Register New User)
  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final cedula = _cedulaController.text.trim();

      print("🔍 DEBUG: Attempting Registration -> Name: '$name', Cedula: '$cedula'");

      // 1. Create User in DB
      await MongoDataSource().createUser(name, cedula);

      // 2. Fetch the newly created user to get the Mongo _id
      final newUser = await MongoDataSource().getUserByCedula(cedula);

      if (newUser != null) {
        await _saveAndRedirect(newUser);
      } else {
        throw Exception("User created but could not be retrieved.");
      }

    } catch (e) {
      print("❌ DEBUG: Register Error: $e");
      if (!mounted) return;
      
      String message = "Error al registrar usuario.";
      // Check for specific "already exists" message from your DataSource
      if (e.toString().contains("already exists")) {
        message = "Este usuario ya existe. Por favor, presione 'Continuar experiencia'.";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.orange),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Action for "Continuar experiencia" (Login Existing User)
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final name = _nameController.text.trim();
      final cedula = _cedulaController.text.trim();

      print("🔍 DEBUG: Attempting Login -> Name: '$name', Cedula: '$cedula'");

      // 1. Find user in DB
      var user = await MongoDataSource().getUserByCedulaAndName(cedula, name);

      if (user != null) {
        await _saveAndRedirect(user);
      } else {
        print("❌ DEBUG: User returned null.");
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Usuario no encontrado. Verifique sus datos o regístrese."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("❌ DEBUG: Login Exception: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cedulaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Define brand colors based on image
    const mercantilBlue = Color(0xFF0054A6); // Deep blue background
    const buttonLightBlue = Color(0xFF009CDE); 
    const buttonDarkBlue = Color(0xFF0054A6);

    return Scaffold(
      backgroundColor: mercantilBlue, // Solid blue background
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo Placeholder (Top)
              const Padding(
                padding: EdgeInsets.only(bottom: 20.0),
                child: Text(
                  "100 años", 
                  style: TextStyle(
                    color: Colors.white, 
                    fontSize: 28, 
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic
                  ),
                ),
              ),
              
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Card(
                  elevation: 0, 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30.0, horizontal: 25.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header Text
                          const Text(
                            "Registro para participar en la experiencia",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18, 
                              color: mercantilBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            "Completa tus datos para comenzar la experiencia",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14, 
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Success Banner
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9), // Light green
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.green.shade200)
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check, color: Colors.green[700], size: 20),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    "Código QR escaneado exitosamente",
                                    style: TextStyle(color: Colors.green[800], fontSize: 13),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 25),
                          
                          // Cedula Field
                          _buildLabel(Icons.credit_card, "Documento de Identidad"),
                          const SizedBox(height: 8),
                          _buildInputField(
                            controller: _cedulaController, 
                            hint: "Ingresa tu documento",
                            isNumber: true,
                            validator: (value) {
                                if (value == null || value.isEmpty) return 'Requerido';
                                if (!RegExp(r'^[0-9]+$').hasMatch(value)) return 'Solo números';
                                return null;
                            }
                          ),
                          const SizedBox(height: 20),

                          // Name Field
                          _buildLabel(Icons.person_outline, "Nombre"),
                          const SizedBox(height: 8),
                          _buildInputField(
                            controller: _nameController, 
                            hint: "Ingresa tu nombre",
                            validator: (val) => val == null || val.isEmpty ? 'Requerido' : null
                          ),
                          
                          const SizedBox(height: 30),
                          
                          // Primary Button (Register) - "Comenzar"
                          Container(
                            width: double.infinity,
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [buttonLightBlue, buttonDarkBlue],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: [
                                BoxShadow(
                                  color: buttonDarkBlue.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                )
                              ]
                            ),
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _handleRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.rocket_launch, size: 20),
                                        SizedBox(width: 8),
                                        Text("Comenzar experiencia", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                            ),
                          ),

                          const SizedBox(height: 15),

                          // Secondary Button (Login) - "Continuar"
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton(
                              onPressed: _isLoading ? null : _handleLogin,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: buttonLightBlue, width: 1.5),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                foregroundColor: buttonDarkBlue,
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.login, size: 20), 
                                  SizedBox(width: 8),
                                  Text("Continuar experiencia", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 30),
                          
                          // Footer Legal Text
                          const Text(
                            "Al registrarte aceptas participar en la experiencia Mercantil | De la Moneda al Click | Evolución Digital",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 10, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper widget for the Input Labels
  Widget _buildLabel(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[700]),
        const SizedBox(width: 8),
        Text(
          text,
          style: TextStyle(
            color: Colors.grey[800],
            fontWeight: FontWeight.w600,
            fontSize: 14
          ),
        ),
      ],
    );
  }

  // Helper widget for the Input Fields
  Widget _buildInputField({
    required TextEditingController controller, 
    required String hint, 
    bool isNumber = false,
    String? Function(String?)? validator
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      validator: validator,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.grey[100], 
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey[400]),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none, 
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade200), 
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.blue, width: 1),
        ),
      ),
    );
  }
}