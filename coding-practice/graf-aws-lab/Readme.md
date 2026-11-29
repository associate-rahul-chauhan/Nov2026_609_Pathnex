first backend

  2. Backend ke liye S3 bucket banao (ek baar, manually)

  aws s3api create-bucket --bucket <your-bucket-name> --region ap-south-1 `
    --create-bucket-configuration LocationConstraint=ap-south-1

  aws s3api put-bucket-versioning --bucket <your-bucket-name> `
    --versioning-configuration Status=Enabled

    

• scrape_interval: 20s: Prometheus har 20 second mein targets (jaise target EC2 ka node exporter) se metrics
  kheenchta hai. Ye data collection hai. Isse tay hota hai ki graph mein har data point ke beech kitna gap hoga.

  evaluation_interval: 30s: Prometheus har 30 second mein apne rules check karta hai, yaani alerting rules (jaise
  "CPU 90% se upar hai?") aur recording rules (pre-calculated queries). Ye already store ho chuke data par chalta
  hai, targets se baat nahi karta.

  Example
  - Har 20s mein CPU ka naya sample aata hai.
  - Har 30s mein rule chalta hai, jaise cpu > 90, aur latest stored data dekhkar alert fire karta hai ya nahi.

  Dhyan rakho
  - Rules sirf tabhi kaam karte hain jab rule_files: section mein rules diye ho. Tumhari config mein abhi nahi dikh
  raha, to evaluation_interval ka abhi koi asar nahi hoga.
  - Aam practice mein dono ko barabar ya evaluation ko scrape ka multiple rakhte hain (jaise 20s aur 20s/40s).
  Evaluation scrape se tez rakhne ka fayda nahi, kyunki naya data to scrape interval par hi aata hai.

  user_data: startup script to server when the instance boots for the first time in tf