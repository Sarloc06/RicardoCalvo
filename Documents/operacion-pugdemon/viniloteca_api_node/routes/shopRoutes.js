const express = require('express');
const router = express.Router();
const shopController = require('../controllers/shopController'); 

// Definimos las rutas
router.get('/stores', shopController.getStores); 
router.get('/reviews', shopController.getReviews);
router.post('/add_review', shopController.addReview);

module.exports = router;