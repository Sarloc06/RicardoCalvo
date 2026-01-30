const express = require('express');
const router = express.Router();
const profileController = require('../controllers/profileController');
const upload = require('../middlewares/upload');

router.get('/profile', profileController.getProfile);
router.post('/update_description', profileController.updateDescription);
router.post('/upload_profile_picture', upload.single('image'), profileController.uploadPhoto);

module.exports = router;