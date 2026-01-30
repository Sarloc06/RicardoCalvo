const db = require('../config/db');
const path = require('path');
const fs = require('fs');

// 1. OBTENER PERFIL (CORREGIDO)
exports.getProfile = (req, res) => {
    const userId = req.query.id;
    if (!userId) return res.json({ success: false, message: "ID requerido" });

    // Usamos el alias 'fecha_formateada' para que coincida con la lógica
    const sql = `
        SELECT token_usuario, nombre, aportaciones, descripcion, ruta_foto, 
        DATE_FORMAT(fecha_union, '%d/%m/%Y') as fecha_formateada 
        FROM USUARIO WHERE id_usuario = ?
    `;

    db.query(sql, [userId], (err, results) => {
        if (err || results.length === 0) return res.json({ success: false, message: "No encontrado" });
        const user = results[0];
        
        // Construimos la URL completa para la foto
        let fullUrl = null;
        if (user.ruta_foto) {
             if (user.ruta_foto.startsWith('http')) fullUrl = user.ruta_foto;
             else fullUrl = `${req.protocol}://${req.get('host')}${user.ruta_foto}`;
        }

        // --- AQUÍ ESTABA EL PROBLEMA ---
        // Mapeamos manualmente para asegurar que los nombres coincidan con Flutter
        res.json({
            success: true,
            data: {
                token: user.token_usuario,      // Flutter espera 'token'
                nombre: user.nombre,
                aportaciones: user.aportaciones,
                descripcion: user.descripcion || "¡Hola! Aún no he escrito una descripción.",
                fecha_union: user.fecha_formateada, // Flutter espera 'fecha_union' con el formato
                ruta_foto: fullUrl
            }
        });
    });
};

// 2. ACTUALIZAR DESCRIPCIÓN
exports.updateDescription = (req, res) => {
    const { id_usuario, descripcion } = req.body;
    const sql = "UPDATE USUARIO SET descripcion = ? WHERE id_usuario = ?";
    
    db.query(sql, [descripcion, id_usuario], (err, result) => {
        if (err) return res.json({ success: false, message: err.message });
        res.json({ success: true, message: "Actualizado" });
    });
};

// 3. SUBIR FOTO
exports.uploadPhoto = (req, res) => {
    const { id_usuario, token } = req.body;
    const file = req.file;
    if (!file) return res.json({ success: false, message: "No hay archivo" });

    // Renombrar con el token
    const ext = path.extname(file.originalname);
    const newFilename = `${token}${ext}`;
    const oldPath = file.path;
    const newPath = path.join(path.dirname(file.path), newFilename);

    try {
        if (fs.existsSync(newPath)) fs.unlinkSync(newPath);
        fs.renameSync(oldPath, newPath);

        // Guardar ruta relativa en BD
        // Nota: multer guarda en 'uploads/', así que añadimos '/' al principio
        const dbPath = `/uploads/${newFilename}`; 
        const fullUrl = `${req.protocol}://${req.get('host')}${dbPath}`;

        db.query("UPDATE USUARIO SET ruta_foto = ? WHERE id_usuario = ?", [dbPath, id_usuario], (err) => {
            if (err) return res.json({ success: false, message: err.message });
            res.json({ success: true, message: "Foto guardada", data: { url: fullUrl } });
        });
    } catch (e) {
        res.json({ success: false, message: e.message });
    }
};