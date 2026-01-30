const multer = require('multer');
const path = require('path');
const fs = require('fs');

// 1. Configurar rutas de carpetas
// __dirname es la carpeta 'middlewares', así que subimos un nivel con '..' para ir a la raíz
const uploadDir = path.join(__dirname, '../uploads');
const topicsDir = path.join(uploadDir, 'topics');

// 2. Crear carpetas si no existen
if (!fs.existsSync(uploadDir)) {
    fs.mkdirSync(uploadDir);
}
if (!fs.existsSync(topicsDir)) {
    fs.mkdirSync(topicsDir);
}

// 3. Configuración de almacenamiento de Multer
const storage = multer.diskStorage({
    destination: function (req, file, cb) {
        // Guardamos todo en 'uploads/' por defecto
        cb(null, 'uploads/');
    },
    filename: function (req, file, cb) {
        // Generamos un nombre único para evitar que se sobrescriban
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        cb(null, uniqueSuffix + path.extname(file.originalname));
    }
});

// 4. Inicializar Multer
const upload = multer({ storage: storage });

// 5. ¡IMPORTANTE! Exportar la instancia directamente
module.exports = upload;