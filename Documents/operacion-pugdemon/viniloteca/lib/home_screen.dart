import 'package:flutter/material.dart';
import 'package:viniloteca/custom_app_bar.dart';
import 'package:viniloteca/tiendas.dart';
import 'package:viniloteca/foros.dart';

class HomeScreen extends StatelessWidget {
  final String? nombreUsuario;
  final int? userId;
  final String? userToken;
  final String? userImageUrl;

  const HomeScreen({
    super.key,
    this.nombreUsuario,
    this.userId,
    this.userToken,
    this.userImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    // Matching the beige background from the image
    const Color beigeBg = Color(0xFFFDF5E6);
    
    // Get screen width for responsiveness
    double screenWidth = MediaQuery.of(context).size.width;
    
    // Adaptive sizing: 400x600 as ideal, scales down on smaller screens
    double horizontalPadding = 50;
    double gap = 40;
    
    // Available width after padding and gap
    double availableWidth = screenWidth - (horizontalPadding * 2) - gap;
    
    // Each card takes half, max 400
    double cardWidth = (availableWidth / 2).clamp(150, 400);
    // Maintain 2:3 aspect ratio (400:600)
    double cardHeight = cardWidth * 1.5;
    
    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: nombreUsuario, 
        userId: userId, 
        userToken: userToken, 
        userImageUrl: userImageUrl
      ),
      backgroundColor: beigeBg, // Light beige background
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 40),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Card TIENDAS
              _BigCard(
                label: "TIENDAS",
                // Using asset image
                imageAsset: "assets/imagen.png", 
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TiendasScreen(nombreUsuario: nombreUsuario, userId: userId, userToken: userToken, userImageUrl: userImageUrl))),
                width: cardWidth,
                height: cardHeight,
              ),
              
              // Card FORO
              _BigCard(
                label: "FORO",
                // Using asset image
                imageAsset: "assets/imagenFondo1.png",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ForumListPage(nombreUsuario: nombreUsuario, userId: userId, userToken: userToken, userImageUrl: userImageUrl))),
                width: cardWidth,
                height: cardHeight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigCard extends StatelessWidget {
  final String label;
  final String imageAsset;
  final VoidCallback onTap;
  final double width;
  final double height;

  const _BigCard({
    required this.label, 
    required this.imageAsset, 
    required this.onTap,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.black, // Fallback
          border: Border.all(color: const Color(0xFF800000), width: 3), // Maroon border
          image: DecorationImage(
             image: AssetImage(imageAsset),
             fit: BoxFit.cover,
             colorFilter: const ColorFilter.mode(Colors.black26, BlendMode.darken),
          ),
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(50), // Pill shape
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
                color: Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
