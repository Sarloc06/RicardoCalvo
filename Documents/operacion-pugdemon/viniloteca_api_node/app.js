const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const path = require('path');

const app = express();
const port = 3000;

// Middleware
app.use(cors());
app.use(bodyParser.json());
app.use(bodyParser.urlencoded({ extended: true }));

// Configurar carpeta de subidas pública
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// --- IMPORTAR RUTAS (MVC) ---
const authRoutes = require('./routes/authRoutes');
const profileRoutes = require('./routes/profileRoutes');
const forumRoutes = require('./routes/forumRoutes');
const shopRoutes = require('./routes/shopRoutes'); // <--- ¡NUEVO! Importamos rutas de tiendas

// --- USAR RUTAS ---
app.use('/', authRoutes);
app.use('/', profileRoutes);
app.use('/', forumRoutes);
app.use('/', shopRoutes); // <--- ¡NUEVO! Usamos rutas de tiendas

// Iniciar Servidor
app.listen(port, () => {
    console.log(`🚀 Servidor MVC corriendo en http://localhost:${port}`);
});