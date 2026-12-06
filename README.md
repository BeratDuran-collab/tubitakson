# Spektral Nabız — TÜBİTAK 2204-A (Streamlit)

ESP32 + EKG + OLED → Firebase → Streamlit sitesi → BPM/HRV analizi → frekans ve günlük yaşam önerisi. Sesli asistan: **Zeta**.

## Dosyalar
| Dosya | Görev |
|---|---|
| `app.py` | Giriş noktası: doğrulama, Zeta, gezinme |
| `layout.py`, `sections/` | Banner, sol panel, altbilgi; Analiz / Raporlar / bilgi sayfaları |
| `team.py` | Ekip, görev tanımları, Atatürk sözü |
| `zeta_nlu.py` | Zeta'nın komut anlama motoru (fiil × nesne çözümleme, yazım hatası toleransı) |
| `zeta_assistant.py` | Komut yürütme, onay akışı, sesli yanıt (ElevenLabs → tarayıcı sesi yedeği), isteğe bağlı LLM yedeği |
| `zeta_component/index.html` | Mikrofon, alkış algılama, sürekli dinleme, animasyonlu panel |
| `recommendations.py` | EKG sonucundan durum, frekans ve günlük yaşam önerisi |
| `content.py` | Bilimsel metinler, frekans rehberi, Zeta sunum metinleri |
| `ecg_processing.py` | Taban çizgisi giderme, R tepesi, BPM/SDNN/RMSSD |
| `auth.py`, `mailer.py` | Firebase girişi, e-posta doğrulama, Google OAuth, Gmail SMTP |
| `record_manager.py`, `database.py`, `ui_state.py` | Kayıtlar, Firebase, kalıcı arayüz ayarları |
| `tests/` | `bash tests/run_all.sh` |

## Kurulum
1. `pip install -r requirements.txt`
2. `.streamlit/secrets.toml.example` → Streamlit Cloud *Settings → Secrets* alanına gerçek değerlerle yapıştırın.
3. Firebase Authentication: **E-posta/Şifre** ve **Google** sağlayıcılarını açın; *Authorized domains* listesine `uygulamaniz.streamlit.app` ekleyin.
4. Dağıtımdan sonra uygulamayı **Reboot** edin.

## Google girişi (düzeltilen hata)
"Oturum doğrulaması başarısız" hatası, Google'a gidip dönerken Streamlit oturumunun sıfırlanması ve kaydedilen `state` değerinin kaybolmasından kaynaklanıyordu. Artık `state` ve PKCE doğrulayıcı **imzalı ve durumsuz** üretilir. Hâlâ hata alırsanız ekranda Google'ın verdiği gerçek neden yazılır:
- `redirect_uri_mismatch` → `GOOGLE_REDIRECT_URI`, Google Cloud *Authorized redirect URIs* ile birebir aynı olmalı (https, sondaki `/` dahil).
- `invalid_client` → Client ID/Secret hatalı.
- `INVALID_IDP_RESPONSE` → Firebase'in Google sağlayıcısındaki **Web client** ile aynı OAuth istemcisini kullanın (Google Cloud > Credentials > "Web client (auto created by Google Service)").

## E-posta doğrulama ve Gmail
- **Gmail yapılandırılmışsa** (`SMTP_USER`, `SMTP_APP_PASSWORD`): hesap açılınca adrese **kendi Gmail hesabınızdan** (gönderen: *Spektral Nabız <hesabınız@gmail.com>*) 6 haneli doğrulama kodu gider; kod siteye girilir. Doğrulama sunucu sırrıyla imzalanarak kaydedilir, istemci sahte üretemez. Doğrulanmadan siteye girilemez.
- **Gmail yapılandırılmamışsa** Firebase bağlantısı kullanılır (gönderen `noreply@…firebaseapp.com` olur; bu adres Firebase'in kendi kısıtıdır, kodla değiştirilemez).
- Doğrulanmış ilk girişte Gmail'den marka uyumlu *hoş geldiniz* e-postası gider.
- **Şifre sıfırlama** e-postası yalnızca Firebase'in kendi bağlantısıyla çalışabildiği için Firebase'den gelir. Gönderen adını/konu/metni Firebase Console > Authentication > Templates > *Password reset* bölümünden (kalem simgesi) Türkçe ve resmi hâle getirin.
- Realtime Database kuralları (kullanıcı yalnızca kendi alanına erişir; ESP32 yolu yalnızca giriş yapmış kullanıcılarca okunur):
```json
{"rules":{"users":{"$uid":{".read":"auth != null && auth.uid === $uid",".write":"auth != null && auth.uid === $uid"}},
 "gruplar":{".read":"auth != null",".write":false}}}
```
ESP32 `gruplar` yoluna yazıyorsa `.write` kuralını cihazınızın kimlik doğrulamasına göre ayarlayın.
- Kullanıcının **profil fotoğrafı** Google ile girişte otomatik gelir. E-posta/şifre ile girenlerde Google fotoğrafı alınamaz; baş harfli metalik daire gösterilir.

## Bulut kaydı hatası (düzeltildi)
Kayıt anahtarlarından biri `/` içeriyordu (Firebase anahtarlarında `. $ # [ ] /` yasak), bu yüzden Firebase kaydı reddediyordu. Anahtar `Grup Adı` oldu ve kayıtlar yazılmadan önce yasak karakterlerden arındırılıyor. Başka bir sorun olursa ekranda artık Firebase'in gerçek hata gövdesi görünür (ör. kural reddi).

## Tema ayarı
`.streamlit/config.toml` dosyasının, `streamlit run` komutunun çalıştığı **depo kökünde** durması gerekir. Zip'teki `spektral_nabiz_final/` klasörünü olduğu gibi yüklerseniz dosyalar bir alt klasörde kalır; içindekileri depo köküne taşıyın. Gümüş renkler yine de CSS ile zorlanır.

## Zeta
- Mikrofonu etkinleştir → **iki alkış** → Zeta kapatana kadar **sürekli dinler**; komuttan sonra veya anlayamazsa alkışa dönmez. "Mikrofonu kapat" (düğme ya da sesle) → yeniden açınca iki alkış beklenir. "Alkışsız başlat" düğmesi alkış beklemeden dinletir.
- Komutlardan sonra *"Komut algılandı. …yapıyorum"*; anlaşılmazsa *"Komutu algılayamadım, lütfen tekrar söyleyiniz."*
- Uzaktan konuşma: *Hassasiyet* seçeneği mikrofonu yazılımla güçlendirir (yeni Chrome sürümlerinde konuşma tanımaya da iletilir; eski sürümlerde tarayıcı varsayılan girişini kullanır). Yine de mikrofonu ağza yakın tutmak en etkili yöntemdir.
- Ekip: *proje katılımcıları hakkında bilgi ver*, *projeyi yapanlar*, *görevlendirmeleri söyle*, *Berat Duran kimdir* (sitenin altında da yazar).
- Öneriler parça parça: *günlük yaşam önerilerini söyle*, *nefes önerisini söyle*, *frekans gerekçesini söyle*, *duygu durumumu söyle*, *BPM'imi / SDNN'imi / RMSSD'imi söyle*, *tümünü söyle*. *Bana öneri ver* yalnızca kısa özet verir.
- *Tony Stark bunu bir mağarada yapabildi* → Zeta konuşmadan `assets/audio/tony_stark.mp3` dosyasını çalar. Dosyayı değiştirmek için aynı adla üzerine yazın. (Telifli bir müzik düzenlemesi olduğundan kamuya açık yayında kullanım hakkını göz önünde bulundurun.)
- Örnek komutlar: *test sinyali modunu aç/aktifleştir/başlat/kapat/durdur*, *canlı akışı otomatik yenile*, *veriyi şimdi çek*, *raporlara git*, *grubun adını Ali yap*, *ölçümü bitir ve sonraki veriye geç*, *bana öneri ver*, *önerilen frekansı çal*, *kendini anlat*, *siteyi anlat*, *bana siteyi ve kendini anlatır mısın*, *veri tabanından siteye aktarılan şeyi anlat*, *hangi frekans hangi duyguya etki ediyor*, *kayıtları sil* (onay ister).
- Ses duyulmuyorsa: Zeta panelinin altındaki **"Zeta · yazıyla komut ve ses tanılama"** bölümünde ElevenLabs durumu ve gerçek hata nedeni yazar; ElevenLabs başarısız olursa tarayıcının kendi sesi otomatik devreye girer. ElevenLabs ücretsiz planda kütüphane seslerini API ile kullanmaya izin vermez.
- `ANTHROPIC_API_KEY` tanımlarsanız kural tabanlı motorun anlamadığı cümleler güvenli bir niyet listesine eşlenir (isteğe bağlı, gerçek anahtarla ayrıca denenmelidir).

## Önemli
- Zeta'nın kural tabanlı motoru ve öneri etiketleri araştırma prototipidir; tıbbi tanı değildir. Frekans eşleşmeleri deneysel hipotezdir (bkz. *Proje & Bilimsel Notlar*).
- Kaynakçayı jüriden önce orijinallerinden doğrulayın.
- Logo: yeni logoyu `assets/logo.png` ve `zeta_component/logo.png` üzerine kopyalayın.
