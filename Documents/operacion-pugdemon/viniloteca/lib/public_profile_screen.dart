import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/custom_app_bar.dart';

class PublicProfileScreen extends StatefulWidget {
  final int userId; 
  final int? currentUserId; 
  final String? currentUserName;
  final String? currentUserToken;
  final String? currentUserImage;

  const PublicProfileScreen({
    super.key,
    required this.userId,
    this.currentUserId,
    this.currentUserName,
    this.currentUserToken,
    this.currentUserImage,
  });

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  bool _isLoading = true;
  String _userName = "Cargando...";
  String _userToken = "";
  int _userContributions = 0;
  String _memberSince = "";
  String _description = "";
  String _profileImageUrl = "";

  final String baseUrl = "http://localhost:3000";

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/profile?id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final userData = data['data'];
          if (!mounted) return;
          
          String rawUrl = userData['ruta_foto'] ?? "";
          
          // Asegurar URL absoluta
          if (rawUrl.isNotEmpty) {
            rawUrl = rawUrl.trim();
            if (!rawUrl.startsWith("http")) {
              if (rawUrl.startsWith("/")) {
                rawUrl = rawUrl.substring(1);
              }
              rawUrl = "$baseUrl/$rawUrl";
            }
          }
          
          setState(() {
            _userName = userData['nombre'] ?? 'Usuario';
            _userToken = userData['token_usuario'] ?? userData['token'] ?? 'UNKNOWN';
            _userContributions = userData['aportaciones'] ?? 0;
            _memberSince = userData['fecha_union'] ?? "";
            _description = userData['descripcion'] ?? "";
            _profileImageUrl = rawUrl;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() {
        _isLoading = false;
        _userName = "Usuario no encontrado";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color beigeBg = Color(0xFFFDF5E6);
    const Color cardBeige = Color(0xFFE6D5B5);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFE6D5B5),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF800000)),
        ),
      );
    }

    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.currentUserName,
        userId: widget.currentUserId,
        userToken: widget.currentUserToken,
        userImageUrl: widget.currentUserImage,
      ),
      backgroundColor: beigeBg,
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                // Top Profile Section
                Container(
                  width: 800,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left Photo (cuadrado, no editable)
                      Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Image.network(
                          _profileImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Icon(Icons.person, size: 80, color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(width: 30),
                      // Right Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _userName,
                                  style: const TextStyle(
                                    fontSize: 40,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'RobotoCondensed',
                                  ),
                                ),
                                Text(
                                  "#$_userToken",
                                  style: TextStyle(
                                    fontSize: 30,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Aportaciones: $_userContributions",
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  "Desde: $_memberSince",
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            Container(
                              width: double.infinity,
                              height: 200,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: cardBeige,
                                border: Border.all(color: Colors.black, width: 2),
                              ),
                              child: SingleChildScrollView(
                                child: Text(
                                  _description.isEmpty
                                      ? "Este usuario no tiene descripción."
                                      : _description,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontFamily: 'RobotoCondensed',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                // Divider
                Container(height: 2, width: double.infinity, color: Colors.black),
              ],
            ),
          ),
        ),
      ),
    );
  }
}