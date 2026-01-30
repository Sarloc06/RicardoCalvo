import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/foros.dart';
import 'package:viniloteca/topic_detail_screen.dart';

class FavoritosScreen extends StatefulWidget {
  final String? nombreUsuario;
  final int? userId;
  final String? userToken;
  final String? userImageUrl;

  const FavoritosScreen({
    super.key,
    this.nombreUsuario,
    this.userId,
    this.userToken,
    this.userImageUrl,
  });

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  List<ForumPost> _favPosts = [];
  bool _isLoading = true;
  final String baseUrl = "http://localhost:3000";

  @override
  void initState() {
    super.initState();
    _fetchFavorites();
  }

  Future<void> _fetchFavorites() async {
    if (widget.userId == null) {
      setState(() => _isLoading = false);
      return;
    }
    try {
      final response = await http.get(Uri.parse('$baseUrl/mis_favoritos?user_id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _favPosts = (data['data'] as List<dynamic>)
                  .map((json) => ForumPost.fromJson(json))
                  .toList();
              _isLoading = false;
            });
          }
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error fetching favorites: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildFavCard(ForumPost post) {
    const titleStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.black);
    const userStyle = TextStyle(fontSize: 16, color: Colors.black87);
    
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TopicDetailScreen(
              post: post,
              currentUserId: widget.userId ?? 0,
              currentUserName: widget.nombreUsuario,
              currentUserToken: widget.userToken,
              currentUserImage: widget.userImageUrl,
            )
          ),
        ).then((_) => _fetchFavorites());
      },
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.black, width: 2)),
        ),
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Left
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 1)),
              child: Image.network(
                post.imagePath,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Container(
                  color: Colors.black,
                  child: const Icon(Icons.music_note, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 15),
            
            // Content Right
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    post.title,
                    style: titleStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  
                  // Author
                  Text(
                    post.user,
                    style: userStyle,
                  ),
                  const SizedBox(height: 6),
                  
                  // Description/Body
                  Text(
                    post.body,
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  
                  // Icons Row
                  Row(
                    children: [
                      const Icon(Icons.favorite, color: Color(0xFF800000), size: 18),
                      const SizedBox(width: 12),
                      Icon(post.myVote == 1 ? Icons.thumb_up : Icons.thumb_up_alt_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text('${post.likes}', style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 12),
                      Icon(post.myVote == -1 ? Icons.thumb_down : Icons.thumb_down_alt_outlined, size: 16),
                      const SizedBox(width: 4),
                      Text('${post.dislikes}', style: const TextStyle(fontSize: 12)),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color darkRed = Color(0xFF800000);
    const Color creamColor = Color(0xFFE6D5B5);

    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.nombreUsuario,
        userId: widget.userId,
        userToken: widget.userToken,
        userImageUrl: widget.userImageUrl,
      ),
      backgroundColor: darkRed,
      body: Column(
        children: [
          const SizedBox(height: 30),
          
          // Header + Content pegados
          Expanded(
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1200),
                margin: const EdgeInsets.symmetric(horizontal: 50, vertical: 0),
                child: Column(
                  children: [
                    // Header pegado a la tarjeta (sin borde inferior)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: const BoxDecoration(
                        color: creamColor,
                        border: Border(
                          top: BorderSide(color: Colors.black, width: 2),
                          left: BorderSide(color: Colors.black, width: 2),
                          right: BorderSide(color: Colors.black, width: 2),
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          "MIS FAVORITOS",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                    
                    // Contenido pegado al header
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: creamColor,
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: _isLoading
                          ? const Center(child: CircularProgressIndicator(color: Color(0xFF800000)))
                          : widget.userId == null
                            ? const Center(
                                child: Text(
                                  "Debes iniciar sesión para ver favoritos",
                                  style: TextStyle(color: Colors.black54, fontSize: 18),
                                ),
                              )
                            : _favPosts.isEmpty
                              ? const Center(
                                  child: Text(
                                    "No tienes favoritos aún",
                                    style: TextStyle(color: Colors.black54, fontSize: 18),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.all(0),
                                  itemCount: _favPosts.length,
                                  itemBuilder: (ctx, i) => _buildFavCard(_favPosts[i]),
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
