import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:viniloteca/custom_app_bar.dart';

class ProfileScreen extends StatefulWidget {
  final int currentUserId;
  final String currentUserToken;
  final String? currentUserImage;
  final String? currentUserName;

  const ProfileScreen({
    super.key,
    required this.currentUserId,
    required this.currentUserToken,
    this.currentUserImage,
    this.currentUserName,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  bool _isEditingDescription = false;
  bool _isLoading = true;

  final ImagePicker _picker = ImagePicker();

  String _userName = "";
  String _userToken = "";
  int _userContributions = 0;
  String _memberSince = "";
  String _profileImageUrl = "";

  final String baseUrl = "http://localhost:3000";

  late final String getProfileUrl = "$baseUrl/profile";
  late final String updateDescUrl = "$baseUrl/update_description";
  late final String uploadPhotoUrl = "$baseUrl/upload_profile_picture";

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final response = await http.get(Uri.parse('$getProfileUrl?id=${widget.currentUserId}'));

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

            if (kIsWeb) {
              rawUrl += "?v=${DateTime.now().millisecondsSinceEpoch}";
            }
          }

          setState(() {
            _userName = userData['nombre'] ?? "Usuario";
            _userToken = userData['token_usuario'] ?? userData['token'] ?? "UNKNOWN";
            _userContributions = userData['aportaciones'] ?? 0;
            _memberSince = userData['fecha_union'] ?? "";
            _descriptionController.text = userData['descripcion'] ?? "";
            _profileImageUrl = rawUrl;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error perfil: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile == null) return;

      setState(() => _isLoading = true);

      var request = http.MultipartRequest('POST', Uri.parse(uploadPhotoUrl));
      request.fields['id_usuario'] = widget.currentUserId.toString();
      request.fields['token'] = _userToken;

      if (kIsWeb) {
        var bytes = await pickedFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes('image', bytes, filename: 'upload.jpg'));
      } else {
        request.files.add(await http.MultipartFile.fromPath('image', pickedFile.path));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          String newUrl = data['data']['url'] ?? "";

          if (newUrl.isNotEmpty && !newUrl.startsWith("http")) {
            if (newUrl.startsWith("/")) newUrl = newUrl.substring(1);
            newUrl = "$baseUrl/$newUrl";
          }

          newUrl += "?v=${DateTime.now().millisecondsSinceEpoch}";

          setState(() {
            _profileImageUrl = newUrl;
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto actualizada'), backgroundColor: Colors.green),
          );
        } else {
          _showError(data['message']);
          setState(() => _isLoading = false);
        }
      } else {
        _showError('Error al subir imagen');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveDescription() async {
    try {
      final response = await http.post(
        Uri.parse(updateDescUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_usuario': widget.currentUserId,
          'descripcion': _descriptionController.text
        }),
      );

      if (response.statusCode == 200) {
        setState(() => _isEditingDescription = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Descripción guardada'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      _showError('Error al guardar: $e');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color beigeBg = Color(0xFFFDF5E6); 
    const Color cardBeige = Color(0xFFE6D5B5);

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFE6D5B5),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF800000))),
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
                       // Left Photo - Clickable para cambiar (cuadrado)
                       GestureDetector(
                         onTap: _pickAndUploadImage,
                         child: Container(
                           width: 200, height: 200, // Cuadrado
                           decoration: BoxDecoration(
                             color: Colors.white,
                             border: Border.all(color: Colors.black, width: 2),
                           ),
                           child: Stack(
                             children: [
                               // Imagen que llena todo el contenedor
                               Positioned.fill(
                                 child: ClipRect(
                                   child: Image.network(
                                     _profileImageUrl, 
                                     fit: BoxFit.cover,
                                     errorBuilder: (_, __, ___) => const Center(
                                       child: Icon(Icons.person, size: 80, color: Colors.grey),
                                     ),
                                   ),
                                 ),
                               ),
                               // Icono de cámara
                               Positioned(
                                 bottom: 8,
                                 right: 8,
                                 child: Container(
                                   padding: const EdgeInsets.all(6),
                                   decoration: BoxDecoration(
                                     color: Colors.red[800],
                                     shape: BoxShape.circle,
                                   ),
                                   child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                                 ),
                               )
                             ],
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
                                 Text(_userName, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, fontFamily: 'RobotoCondensed')),
                                 Text("#${_userToken}", style: TextStyle(fontSize: 30, color: Colors.grey[600])),
                               ],
                             ),
                             const SizedBox(height: 10),
                             Row(
                               mainAxisAlignment: MainAxisAlignment.spaceBetween,
                               children: [
                                 Text("Aportaciones: ${_userContributions}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                                 Text("Desde: ${_memberSince}", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                               ],
                             ),
                             const SizedBox(height: 30),
                             // Description Box - Editable
                             Container(
                               width: double.infinity,
                               height: 200,
                               padding: const EdgeInsets.all(20),
                               decoration: BoxDecoration(
                                 color: cardBeige,
                                 border: Border.all(color: Colors.black, width: 2),
                               ),
                               child: Row(
                                 crossAxisAlignment: CrossAxisAlignment.start,
                                 children: [
                                   Expanded(
                                     child: _isEditingDescription
                                       ? TextField(
                                           controller: _descriptionController,
                                           maxLines: 5,
                                           decoration: const InputDecoration(
                                             border: InputBorder.none,
                                             hintText: 'Escribe algo sobre ti...',
                                             isDense: true,
                                           ),
                                           style: const TextStyle(fontSize: 16),
                                         )
                                       : SingleChildScrollView(
                                           child: Text(
                                             _descriptionController.text.isEmpty
                                               ? "Sin descripción..."
                                               : _descriptionController.text,
                                             style: const TextStyle(fontSize: 18, fontFamily: 'RobotoCondensed'),
                                           ),
                                         ),
                                   ),
                                   const SizedBox(width: 10),
                                   InkWell(
                                     onTap: () {
                                       setState(() {
                                         if (_isEditingDescription) {
                                           _saveDescription();
                                         } else {
                                           _isEditingDescription = true;
                                         }
                                       });
                                     },
                                     child: Icon(
                                       _isEditingDescription ? Icons.check_circle : Icons.edit,
                                       color: _isEditingDescription ? Colors.green : Colors.black,
                                       size: 28,
                                     ),
                                   ),
                                 ],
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
