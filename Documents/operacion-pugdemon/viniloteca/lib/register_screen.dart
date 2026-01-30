import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // URL para Node.js en escritorio (localhost)
  final String apiUrl = "http://localhost:3000/register";

  Future<void> _register() async {
    // 1. Validar contraseñas
    if (_passwordController.text != _confirmPasswordController.text) {
      _showError('Las contraseñas no coinciden');
      return;
    }
    
    // 2. Validar campos no vacíos
    if (_nameController.text.isEmpty || _emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showError('Todos los campos son obligatorios');
      return;
    }

    // 3. Generar Token (Mantenemos tu lógica original)
    String token = "TKN${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}";

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': _nameController.text,
          'email': _emailController.text,
          'password': _passwordController.text,
          'token': token,
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        _showSuccess('¡Registro completado con éxito!');
        // Volvemos al login tras el registro
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      } else {
        final res = jsonDecode(response.body);
        _showError(res['message'] ?? 'Error al registrarse');
      }
    } catch (e) {
      _showError('Error de conexión con el servidor');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF800000), // Rojo oscuro ajustado a la imagen
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 400, // Ancho contenido similar a la imagen
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 30),
            decoration: BoxDecoration(
              color: const Color(0xFFe6d5b5), // Beige similar a la imagen
              borderRadius: BorderRadius.circular(20), // Bordes de la tarjeta redondeados
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TÍTULO
                const Text(
                  'REGÍSTRATE',
                  style: TextStyle(
                    fontSize: 32, 
                    fontWeight: FontWeight.w900, 
                    color: Colors.black,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 30),

                // CAMPOS DE TEXTO
                _buildField("Nombre:", _nameController),
                _buildField("Correo electrónico:", _emailController),
                _buildField("Contraseña:", _passwordController, obscure: true),
                _buildField("Repetir contraseña:", _confirmPasswordController, obscure: true),

                const SizedBox(height: 20),

                // BOTÓN REGISTRARSE
                SizedBox(
                  height: 45,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF800000), // Mismo rojo del fondo
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30), // Botón tipo píldora
                      ),
                    ),
                    onPressed: _register,
                    child: const Text(
                      'REGISTRATE', // Sin tilde en el botón según la imagen
                      style: TextStyle(
                        fontSize: 16, 
                        fontWeight: FontWeight.normal
                      ),
                    ),
                  ),
                ),
                
                const SizedBox(height: 20),

                // LINK INICIAR SESIÓN
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context, 
                      MaterialPageRoute(builder: (context) => const LoginScreen())
                    );
                  },
                  child: const Text(
                    'Iniciar sesión',
                    style: TextStyle(
                      color: Colors.black, 
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget rediseñado para coincidir con la imagen (labels fuera, inputs redondeados blancos)
  Widget _buildField(String label, TextEditingController controller, {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 5, bottom: 5),
            child: Text(
              label, 
              style: const TextStyle(
                fontWeight: FontWeight.w500, 
                fontSize: 15,
                color: Colors.black87
              )
            ),
          ),
          SizedBox(
            height: 45, // Altura fija para simular el estilo de la imagen
            child: TextField(
              controller: controller,
              obscureText: obscure,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF2F4F8), // Blanco ligeramente azulado/grisaceo
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30), // Bordes muy redondeados
                  borderSide: BorderSide.none, // Sin borde visible
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}