# PDF Soru Çözüm & Akıllı Defter

Bu uygulama, öğrencilerin ve sınavlara hazırlananların PDF formatındaki testleri çözebilmesi, not alabilmesi ve öğrendiklerini pekiştirebilmesi için tasarlanmış kapsamlı bir masaüstü/mobil eğitim platformudur.

## Temel Özellikler

* **Gelişmiş PDF Okuyucu ve Soru Çözüm Alanı:** PDF'lerinizi içe aktarın, üzerine çizim yapın, not alın. İstediğiniz soruyu "Odaklanma Modu" ile seçerek sonsuz beyaz tahtaya aktarın ve rahatça çözün.
* **Kişisel Not Defteri ve Zettelkasten:** Kendi not defterlerinizi oluşturun, Markdown destekli metin editörüyle zengin içerikler hazırlayın ve notlarınızı birbirine bağlayarak (Zettelkasten) bilgi ağınızı kurun.
* **Akıllı Flashcard (Bilgi Kartları) Sistemi:** SM-2 aralıklı tekrar algoritması (Spaced Repetition) ile öğrendiklerinizi kalıcı hale getirin.
* **Yapay Zeka Destekli Sözlük (Gemini AI):** PDF içerisindeki metinleri YDS/Akademik odaklı tarayarak önemli kelimeleri, anlamlarını, eş/zıt anlamlılarını ve örnek cümlelerini otomatik olarak sözlüğünüze ekleyin.
* **Sonsuz Tuval (Canvas):** Fikirlerinizi görselleştirin, zihin haritaları oluşturun ve serbest çizim yapın.
* **Pomodoro Zamanlayıcı:** Çalışma ve mola sürelerinizi yöneterek odaklanmanızı artırın.
* **Tema Desteği:** Açık, Koyu, Sepya, Gece Mavisi, Pastel ve Hacker (Neon) temalarıyla gözünüzü yormadan çalışın.

## Kurulum ve Çalıştırma

1. Flutter SDK'nın sisteminizde kurulu olduğundan emin olun.
2. Proje dizinine giderek bağımlılıkları yükleyin:
   ```bash
   flutter pub get
   ```
3. Uygulamayı çalıştırın (Linux, Windows, macOS veya Mobil):
   ```bash
   flutter run -d linux
   ```

## Yapay Zeka Entegrasyonu

Uygulamanın "Akıllı Sözlük" özelliğini kullanabilmek için Ayarlar menüsünden geçerli bir **Google Gemini API Anahtarı** eklemeniz gerekmektedir. Anahtar cihazınızda yerel olarak güvenli bir şekilde saklanır.
