const db = require('../config/db');

// 1. OBTENER LISTA DE TIENDAS (Lógica de tu amigo adaptada a MVC)
exports.getStores = (req, res) => {
    // Consulta SQL proporcionada por tu amigo
    const sql = `
        SELECT 
            id_tienda AS id, 
            nombre AS title, 
            4 AS rating, -- Valor fijo por ahora (según tu código)
            'vinilos, música, tienda' AS tags, -- Valor fijo por ahora
            ruta_foto AS imagePath, 
            descripcion AS description,
            localizacion AS location 
        FROM TIENDA
    `;

    db.query(sql, (err, results) => {
        if (err) return res.json({ success: false, message: err.message });

        // Procesamos la URL de la imagen para que sea completa (http://localhost...)
        const data = results.map(item => ({
            ...item,
            imagePath: item.imagePath
                ? (item.imagePath.startsWith('http') ? item.imagePath : `${req.protocol}://${req.get('host')}${item.imagePath}`)
                : `${req.protocol}://${req.get('host')}/uploads/logo.png`
        }));

        res.json({ success: true, data });
    });
};

// 2. OBTENER RESEÑAS
exports.getReviews = (req, res) => {
    const idTienda = req.query.id_tienda;

    const sql = `
        SELECT 
            R.*, 
            U.nombre as nombre_usuario, 
            U.token_usuario
        FROM RESENAS R
        JOIN USUARIO U ON R.id_usuario = U.id_usuario
        WHERE R.id_tienda = ?
        ORDER BY R.likes DESC
    `;

    db.query(sql, [idTienda], (err, result) => {
        if (err) {
            console.log("Error: " + err);
            return res.status(500).json({ success: false, message: 'Error en servidor' });
        }
        res.json({ success: true, data: result });
    });
};

// 3. GUARDAR RESEÑA
exports.addReview = (req, res) => {
    const { id_tienda, id_usuario, text, rating } = req.body;

    console.log("Guardando reseña:", req.body);

    const sql = "INSERT INTO RESENAS (id_tienda, id_usuario, texto, valoracion, likes, dislikes) VALUES (?, ?, ?, ?, 0, 0)";

    db.query(sql, [id_tienda, id_usuario, text, rating], (err, result) => {
        if (err) {
            console.log("Error SQL:", err);
            return res.status(500).json({ success: false, message: 'Error al guardar en BD' });
        }
        res.json({ success: true, message: 'Reseña guardada correctamente' });
    });
};