import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/tiendas.dart';
import 'package:viniloteca/public_profile_screen.dart';

class Review {
  final String user;
  final String userId;
  final int numericId;
  final String date;
  final String text;
  final int rating;
  final Color avatarColor;
  final String? userPhoto;

  Review({
    required this.user,
    required this.userId,
    required this.numericId,
    required this.date,
    required this.text,
    required this.rating,
    required this.avatarColor,
    this.userPhoto,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      user: json['nombre_usuario'] ?? 'Usuario', 
      userId: json['token_usuario'] != null ? "#${json['token_usuario']}" : (json['id_usuario'] != null ? "#${json['id_usuario']}" : '#0000'),
      numericId: json['id_usuario'] ?? 0, 
      date: json['fecha'] ?? '', 
      text: json['texto'] ?? '', 
      rating: (double.tryParse(json['valoracion'].toString()) ?? 5.0).toInt(),
      avatarColor: Colors.blueAccent,
      userPhoto: (json['ruta_foto'] ?? json['foto_usuario'] ?? json['foto'])?.toString().trim(), 
    );
  }
}

class InfoTiendaScreen extends StatefulWidget {
  final Store store;
  final String? nombreUsuario;
  final int? userId;
  final String? userToken;
  final String? userImageUrl;

  const InfoTiendaScreen({
    super.key,
    required this.store,
    this.nombreUsuario,
    this.userId,
    this.userToken,
    this.userImageUrl,
  });

  @override
  State<InfoTiendaScreen> createState() => _InfoTiendaScreenState();
}

class _InfoTiendaScreenState extends State<InfoTiendaScreen> {
  List<Review> _reviews = [];
  bool _isLoading = true;
  final String baseUrl = "http://localhost:3000";
  double _averageRating = 0.0;
  String? _myPhotoUrl;

  @override
  void initState() {
    super.initState();
    _averageRating = widget.store.rating.toDouble();
    _fetchStoreDetails();
    _fetchMyUserData();
  }

  void _calculateAverageRating() {
    if (_reviews.isEmpty) {
      if (mounted) {
        setState(() {
          _averageRating = widget.store.rating.toDouble();
        });
      }
      return;
    }
    double total = 0;
    for (var review in _reviews) {
      total += review.rating;
    }
    if (mounted) {
      setState(() {
        _averageRating = total / _reviews.length;
      });
    }
  }

  Future<void> _fetchMyUserData() async {
    if (widget.userId == null) return;
    try {
      final response = await http.get(Uri.parse('$baseUrl/profile?id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final userData = data['data'];
          if (mounted) {
            setState(() {
              _myPhotoUrl = userData['ruta_foto'];
            });
          }
        }
      }
    } catch (e) {
      print("Error cargando datos de usuario: $e");
    }
  }

  Future<void> _fetchStoreDetails() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/reviews?id_tienda=${widget.store.id}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _reviews = (data['data'] as List).map((json) => Review.fromJson(json)).toList();
              _isLoading = false;
            });
            _calculateAverageRating();
          }
        } else {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _calculateAverageRating();
          }
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          _calculateAverageRating();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _calculateAverageRating();
      }
    }
  }

  Future<void> _postReview(String text, int rating) async {
    final newReview = Review(
      user: widget.nombreUsuario ?? "Yo",
      userId: "#$_myPhotoUrl", 
      numericId: widget.userId!,
      date: "Ahora", 
      text: text,
      rating: rating,
      avatarColor: Colors.teal[200]!,
      userPhoto: _myPhotoUrl, 
    );

    setState(() {
      _reviews.insert(0, newReview);
    });
    _calculateAverageRating();

    try {
      final bodyData = {
          'id_tienda': widget.store.id,
          'id_usuario': widget.userId, 
          'text': text,
          'rating': rating,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/add_review'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Reseña guardada!'), backgroundColor: Colors.green),
        );
        _fetchStoreDetails(); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar'), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error de conexión: $e'), backgroundColor: Colors.red),
      );
    }
  }

  bool _verificarSesion() {
    if (widget.userId == null) { 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Inicia sesión para dejar una reseña"),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return false;
    }
    return true;
  }

  void _mostrarDialogoResena() {
    if (!_verificarSesion()) return;

    final textController = TextEditingController();
    double rating = 5.0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Escribe tu reseña"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Publicando como: ${widget.nombreUsuario}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textController,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: "Cuéntanos tu experiencia...", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Puntuación: "),
                      DropdownButton<double>(
                        value: rating,
                        items: [1, 2, 3, 4, 5].map((e) => DropdownMenuItem(value: e.toDouble(), child: Text(e.toStringAsFixed(0)))).toList(),
                        onChanged: (val) {
                          setDialogState(() => rating = val!);
                        },
                      )
                    ],
                  )
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000)),
                  onPressed: () {
                    if (textController.text.isNotEmpty) {
                      Navigator.pop(context); 
                      _postReview(textController.text, rating.toInt());
                    }
                  },
                  child: const Text("Publicar", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildStoreImage(String path) {
    if (path.isEmpty) {
        return Container(height: 200, color: Colors.grey, child: const Icon(Icons.store, color: Colors.white));
    }

    final cleanPath = path.trim(); 

    if (cleanPath.startsWith('http')) {
      return Image.network(
        cleanPath, 
        width: double.infinity, height: 200, fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey, child: const Icon(Icons.broken_image, color: Colors.white)),
      );
    }
    
    final assetPath = cleanPath.startsWith('assets/') ? cleanPath : 'assets/$cleanPath';
    return Image.asset(
      assetPath, width: double.infinity, height: 200, fit: BoxFit.cover,
      errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey, child: const Icon(Icons.store, color: Colors.white)),
    );
  }

  void _goToUserProfile(int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(
          userId: userId,
          currentUserId: widget.userId,
          currentUserName: widget.nombreUsuario,
          currentUserToken: widget.userToken,
          currentUserImage: widget.userImageUrl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return Scaffold(body: const Center(child: CircularProgressIndicator()));

    const Color beigeBg = Color(0xFFFDF5E6);
    const Color cardBeige = Color(0xFFE6D5B5);

    return Scaffold(
      appBar: MyAppBar(nombreUsuario: widget.nombreUsuario, userId: widget.userId, userToken: widget.userToken, userImageUrl: widget.userImageUrl),
      backgroundColor: beigeBg,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 40),

            // PART 1: Details
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 50.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Imagen principal
                  Container(
                    width: 600,
                    height: 300,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black, width: 2),
                    ),
                    child: _buildStoreImage(widget.store.imagePath),
                  ),
                  const SizedBox(height: 20),
                  // Título
                  Text(
                    widget.store.nombre,
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  // Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(5, (index) {
                          return Icon(
                            index < _averageRating.round() ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 24.0,
                          );
                        }),
                      ),
                      const SizedBox(width: 10),
                      Text("${_averageRating.toStringAsFixed(1)}/5", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(widget.store.localizacion, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 100),
                    child: Text(
                      widget.store.descripcion,
                      style: const TextStyle(fontSize: 18),
                      textAlign: TextAlign.justify,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 50),

            // PART 2: Reviews
            Center(
              child: Container(
                width: 800,
                decoration: BoxDecoration(
                  color: cardBeige,
                  border: Border.all(color: Colors.black, width: 2),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title and average rating
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Reseñas", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                          child: Row(
                            children: [
                              Row(children: List.generate(5, (i) => Icon(Icons.star, size: 16, color: i < _averageRating.round() ? Colors.amber : Colors.grey))),
                              const SizedBox(width: 5),
                              Text("${_averageRating.toStringAsFixed(1)}/5", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Botón Añadir Reseña
                    Center(
                      child: ElevatedButton(
                        onPressed: _mostrarDialogoResena,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF800000),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                        ),
                        child: const Text("AÑADIR RESEÑA", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const Divider(color: Colors.black, thickness: 2, height: 40),

                    // Lista de reseñas
                    SizedBox(
                      height: 400,
                      child: _reviews.isEmpty
                        ? const Center(child: Text("No hay reseñas aún"))
                        : ListView.separated(
                          itemCount: _reviews.length,
                          separatorBuilder: (_, __) => const Divider(color: Colors.black, thickness: 1),
                          itemBuilder: (ctx, i) {
                            final review = _reviews[i];
                            return _buildReviewCard(review);
                          },
                        ),
                    )
                  ],
                ),
              ),
            ),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    Widget profileImage;
    if (review.userPhoto != null && review.userPhoto!.isNotEmpty) {
      final cleanPhoto = review.userPhoto!.trim();
      if (cleanPhoto.startsWith('http')) {
        profileImage = Image.network(
          cleanPhoto,
          width: 50, height: 50, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 30),
        );
      } else {
        final assetPath = cleanPhoto.startsWith('assets/') ? cleanPhoto : 'assets/$cleanPhoto';
        profileImage = Image.asset(
          assetPath,
          width: 50, height: 50, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 30),
        );
      }
    } else {
      profileImage = const Icon(Icons.person, size: 30);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left: User Info (CLICABLE)
          GestureDetector(
            onTap: () => _goToUserProfile(review.numericId),
            child: Column(
              children: [
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(border: Border.all(color: Colors.black)),
                  child: profileImage,
                ),
                const SizedBox(height: 5),
                Text(review.user, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, decoration: TextDecoration.underline)),
                Text(review.userId, style: const TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(width: 15),
          // Right: Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: List.generate(5, (s) => Icon(Icons.star, size: 12, color: s < review.rating ? Colors.amber : Colors.grey))),
                    Text(review.date, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(review.text, style: const TextStyle(fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _SideBox extends StatefulWidget {
  final String title;
  final List<String> items;
  const _SideBox({required this.title, required this.items});

  @override
  State<_SideBox> createState() => _SideBoxState();
}

class _SideBoxState extends State<_SideBox> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    const Color cardBeige = Color(0xFFE6D5B5);
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: cardBeige,
        border: Border.all(color: Colors.black, width: 2),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.black, width: 2))
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(_isExpanded ? Icons.arrow_upward : Icons.arrow_downward, size: 18),
                  const SizedBox(width: 10),
                  Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Expanded(
              child: SizedBox(
                child: Scrollbar(
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: widget.items.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Text(item, style: const TextStyle(fontSize: 13)),
                        )).toList(),
                      ),
                    ),
                  ),
                ),
              ),
            )
        ],
      ),
    );
  }
}
