"""
Agro AI Care — Utilitaires de traitement d'images
Prétraitement identique à celui utilisé pendant l'entraînement
"""

import numpy as np
from PIL import Image
from typing import Optional

# Types MIME acceptés
ALLOWED_TYPES = {
    "image/jpeg",
    "image/jpg",
    "image/png",
    "image/webp",
}


def validate_image(content_type: Optional[str]) -> bool:
    """Vérifie que le type MIME est accepté."""
    if not content_type:
        return False
    return content_type.lower() in ALLOWED_TYPES


def preprocess_image(
    image: Image.Image,
    target_size: tuple[int, int] = (224, 224),
) -> np.ndarray:
    """
    Prétraitement identique au pipeline d'entraînement MobileNetV2.

    Args:
        image: Image PIL RGB
        target_size: Taille cible (224, 224) pour MobileNetV2

    Returns:
        numpy array shape (1, 224, 224, 3) float32, valeurs normalisées [0, 1]
    """
    # Redimensionnement
    image = image.resize(target_size, Image.LANCZOS)

    # Conversion en array numpy
    img_array = np.array(image, dtype=np.float32)

    # Normalisation [0, 255] → [0, 1] (comme dans ImageDataGenerator rescale=1./255)
    img_array = img_array / 255.0

    # Ajout dimension batch → (1, 224, 224, 3)
    img_array = np.expand_dims(img_array, axis=0)

    return img_array


def center_crop(image: Image.Image, size: int = 224) -> Image.Image:
    """
    Recadrage central de l'image (optionnel, améliore la précision).
    
    Args:
        image: Image PIL
        size: Taille du carré de recadrage
    
    Returns:
        Image PIL recadrée
    """
    width, height = image.size
    left   = (width  - size) // 2
    top    = (height - size) // 2
    right  = left + size
    bottom = top  + size

    # Si l'image est plus petite que size, on redimensionne d'abord
    if width < size or height < size:
        image = image.resize((max(size, width), max(size, height)), Image.LANCZOS)
        return center_crop(image, size)

    return image.crop((left, top, right, bottom))


def enhance_image(image: Image.Image) -> Image.Image:
    """
    Amélioration optionnelle de la qualité d'image avant prédiction.
    Utile pour les photos prises dans de mauvaises conditions.
    """
    from PIL import ImageEnhance

    # Légère amélioration du contraste
    enhancer = ImageEnhance.Contrast(image)
    image = enhancer.enhance(1.1)

    # Légère amélioration de la netteté
    enhancer = ImageEnhance.Sharpness(image)
    image = enhancer.enhance(1.1)

    return image
