import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/home_screen.dart';
import 'package:viniloteca/register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // URL para Node.js (ajusta si usas una IP específica o dominio)
  final String apiUrl = "http://localhost:3000/login"; 

  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError("Por favor, rellena todos los campos");
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res['success'] == true) {
          // Extraemos los datos según tu script SQL y lógica de Node
          final String nombre = res['data']['nombre'] ?? 'Usuario';
          final int userId = res['data']['id_usuario'];
          final String token = res['data']['token_usuario'] ?? '';
          final String? rutaFoto = res['data']['ruta_foto'];

          // Navegamos al Home pasando los datos del usuario
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => HomeScreen(
                nombreUsuario: nombre,
                userId: userId,
                userToken: token,
                userImageUrl: rutaFoto != null ? "http://localhost:3000/$rutaFoto" : null,
              ),
            ),
            (route) => false,
          );
        } else {
          _showError(res['message'] ?? "Error al iniciar sesión");
        }
      } else {
        _showError("Error en el servidor: ${response.statusCode}");
      }
    } catch (e) {
      _showError("No se pudo conectar con el servidor");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF800000), // Rojo oscuro (Fondo principal)
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 400, // Ancho controlado similar a la imagen
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 30),
            decoration: BoxDecoration(
              color: const Color(0xFFe6d5b5), // Beige (Fondo de la tarjeta)
              borderRadius: BorderRadius.circular(20), // Bordes redondeados de la tarjeta
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // TÍTULO
                const Text(
                  'INICIA SESIÓN',
                  style: TextStyle(
                    fontSize: 32, 
                    fontWeight: FontWeight.w900, 
                    color: Colors.black,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 30),
                
                // CAMPO EMAIL
                _buildField("Correo electrónico:", _emailController),
                
                // CAMPO CONTRASEÑA
                _buildField("Contraseña:", _passwordController, obscure: true),

                const SizedBox(height: 10),

                // BOTÓN INICIAR SESIÓN
                SizedBox(
                  width: 200, // Ancho del botón ajustado visualmente
                  height: 45,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF800000), // Rojo oscuro
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30), // Botón tipo píldora
                      ),
                    ),
                    onPressed: _login,
                    child: const Text(
                      'INICIAR SESIÓN', 
                      style: TextStyle(
                        fontSize: 16, 
                        fontWeight: FontWeight.normal
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // LINK REGISTRO (Simple, como en la imagen)
                GestureDetector(
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (context) => const RegisterScreen())
                  ),
                  child: const Text(
                    'Registrarme',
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

  // Widget auxiliar para crear los inputs estilo "píldora" blanca
  Widget _buildField(String label, TextEditingController controller, {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 5),
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ),
          SizedBox(
            height: 45, // Altura fija para el input
            child: TextField(
              controller: controller,
              obscureText: obscure,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF2F4F8), // Blanco/Gris muy claro
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30), // Bordes totalmente redondeados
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