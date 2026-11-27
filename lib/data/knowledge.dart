/// Educational glossary. Ranges are typical adult values from common references;
/// laboratories differ, so the range printed on a report always takes priority.
class Term {
  final String id;
  final List<String> names; // lowercase synonyms (English + Arabic)
  final String en, ar; // display names
  final String unit; // common unit
  final String typical; // typical adult range text
  final String whatEn, whatAr;
  final String highEn, highAr, lowEn, lowAr;
  const Term(this.id, this.names, this.en, this.ar, this.unit, this.typical, this.whatEn, this.whatAr,
      {this.highEn = '', this.highAr = '', this.lowEn = '', this.lowAr = ''});
}

const glossary = <Term>[
  Term('hb', ['hemoglobin', 'haemoglobin', 'hgb', 'hb', 'الهيموجلوبين', 'هيموجلوبين', 'الهموجلوبين'], 'Hemoglobin', 'الهيموجلوبين', 'g/dL',
      'about 13.5 to 17.5 (men), 12 to 15.5 (women)',
      'The protein in red blood cells that carries oxygen. It is part of a complete blood count (CBC).',
      'بروتين في كرات الدم الحمراء بيحمل الأكسجين. جزء من صورة الدم الكاملة (CBC).',
      highEn: 'Can be seen with dehydration, living at altitude, smoking, or some blood conditions.',
      highAr: 'ممكن يظهر مع الجفاف أو الإقامة في المرتفعات أو التدخين أو بعض أمراض الدم.',
      lowEn: 'Can be seen with anemia from iron, B12 or folate shortage, blood loss, or chronic illness. A doctor decides the cause.',
      lowAr: 'ممكن يظهر مع الأنيميا بسبب نقص الحديد أو B12 أو الفولات أو نزيف أو مرض مزمن. الطبيب هو اللي يحدد السبب.'),
  Term('wbc', ['wbc', 'white blood cells', 'white blood cell', 'leukocytes', 'كرات الدم البيضاء', 'الكرات البيضاء', 'كرات بيضاء'], 'White blood cells (WBC)', 'كرات الدم البيضاء', 'x10^9/L',
      'about 4 to 11',
      'Cells of the immune system that fight infection.', 'خلايا من الجهاز المناعي بتحارب العدوى.',
      highEn: 'Often rises with infection or inflammation; also with stress or some medicines.',
      highAr: 'غالبا بتزيد مع العدوى أو الالتهاب، وكمان مع التوتر أو بعض الأدوية.',
      lowEn: 'Can happen with some viral infections, some medicines, or bone marrow problems.',
      lowAr: 'ممكن تحصل مع بعض العدوى الفيروسية أو بعض الأدوية أو مشاكل نخاع العظم.'),
  Term('plt', ['platelets', 'platelet', 'plt', 'الصفائح الدموية', 'صفائح'], 'Platelets', 'الصفائح الدموية', 'x10^9/L', 'about 150 to 450',
      'Small cell fragments that help blood clot.', 'أجزاء خلايا صغيرة بتساعد الدم على التجلط.',
      highEn: 'Can rise after infection, with iron deficiency, or after surgery.', highAr: 'ممكن تزيد بعد العدوى أو مع نقص الحديد أو بعد العمليات.',
      lowEn: 'Can be low with some infections, medicines or immune conditions. Low counts can raise bleeding risk.', lowAr: 'ممكن تقل مع بعض العدوى أو الأدوية أو أمراض المناعة. القلة ممكن تزود خطر النزيف.'),
  Term('rbc', ['rbc', 'red blood cells', 'red blood cell', 'كرات الدم الحمراء', 'كرات حمراء'], 'Red blood cells (RBC)', 'كرات الدم الحمراء', 'x10^12/L',
      'about 4.2 to 5.9', 'The cells that carry oxygen. Counted in a CBC.', 'الخلايا اللي بتحمل الأكسجين. بتتعد في صورة الدم.',
      highEn: 'Dehydration, smoking or low oxygen levels can raise it.', highAr: 'الجفاف أو التدخين أو نقص الأكسجين ممكن يرفعوها.',
      lowEn: 'Seen with anemia.', lowAr: 'بتظهر مع الأنيميا.'),
  Term('hct', ['hematocrit', 'haematocrit', 'hct', 'pcv', 'الهيماتوكريت'], 'Hematocrit', 'الهيماتوكريت', '%', 'about 41 to 53 (men), 36 to 46 (women)',
      'The share of your blood volume made of red blood cells.', 'نسبة حجم الدم اللي هي كرات حمراء.'),
  Term('mcv', ['mcv', 'mean corpuscular volume'], 'MCV', 'MCV (حجم الكرية)', 'fL', 'about 80 to 100',
      'Average size of red blood cells. Helps doctors tell kinds of anemia apart.', 'متوسط حجم كرات الدم الحمراء. بيساعد الطبيب يفرق بين أنواع الأنيميا.',
      lowEn: 'Small cells are often linked with iron deficiency or thalassemia trait.', lowAr: 'الكرات الصغيرة بترتبط غالبا بنقص الحديد أو سمة الثلاسيميا.',
      highEn: 'Large cells are often linked with B12 or folate shortage.', highAr: 'الكرات الكبيرة بترتبط غالبا بنقص B12 أو الفولات.'),
  Term('glu', ['glucose', 'fasting glucose', 'fbs', 'fbg', 'blood sugar', 'blood glucose', 'السكر', 'سكر الدم', 'سكر صائم', 'جلوكوز', 'السكر الصائم', 'سكر'], 'Blood glucose', 'سكر الدم', 'mg/dL',
      'fasting about 70 to 99 mg/dL (3.9 to 5.5 mmol/L)',
      'Sugar in the blood. Fasting means no food for at least 8 hours. After eating it is normally higher.',
      'السكر في الدم. الصيام يعني من غير أكل 8 ساعات على الأقل. بعد الأكل بيبقى أعلى طبيعي.',
      highEn: 'Fasting 100 to 125 is often called prediabetes range and 126 or more on repeated tests points toward diabetes. Only a doctor makes that diagnosis.',
      highAr: 'صيام من 100 إلى 125 بيتسمى مرحلة ما قبل السكر، و126 أو أكتر في تحليلين متكررين بيشير للسكري. التشخيص للطبيب فقط.',
      lowEn: 'Below 70 can be low blood sugar, for example with some diabetes medicines or long fasting.', lowAr: 'أقل من 70 ممكن يكون هبوط سكر، مثلا مع بعض أدوية السكر أو الصيام الطويل.'),
  Term('a1c', ['hba1c', 'a1c', 'glycated hemoglobin', 'glycosylated hemoglobin', 'السكر التراكمي', 'التراكمي', 'هيموجلوبين سكري'], 'HbA1c (average sugar)', 'السكر التراكمي', '%',
      'below 5.7 usually; 5.7 to 6.4 prediabetes range; 6.5 or more points toward diabetes',
      'Reflects your average blood sugar over about the last 3 months.', 'بيعكس متوسط سكر الدم في آخر 3 شهور تقريبا.',
      highEn: 'Higher values mean higher average sugar. Your doctor sets your personal target.', highAr: 'القيم الأعلى معناها متوسط سكر أعلى. طبيبك بيحدد هدفك الشخصي.'),
  Term('chol', ['cholesterol', 'total cholesterol', 'الكوليسترول', 'كوليسترول', 'الكوليسترول الكلي'], 'Total cholesterol', 'الكوليسترول الكلي', 'mg/dL', 'below 200 desirable',
      'A fat in the blood. Part of the lipid profile.', 'دهون في الدم. جزء من تحليل الدهون.',
      highEn: 'Raises long-term heart and blood vessel risk together with other factors. Diet, activity and sometimes medicines help; your doctor decides.',
      highAr: 'بيزود خطر القلب والأوعية على المدى الطويل مع عوامل تانية. الغذاء والنشاط وأحيانا الأدوية بتساعد، والطبيب بيقرر.'),
  Term('ldl', ['ldl', 'ldl cholesterol', 'bad cholesterol', 'الكوليسترول الضار', 'ال ال دي'], 'LDL cholesterol', 'الكوليسترول الضار LDL', 'mg/dL', 'below 100 for most adults; targets are personal',
      'Often called "bad" cholesterol because high levels add to plaque in arteries.', 'بيتسمى الكوليسترول الضار لأن ارتفاعه بيزود ترسبات الشرايين.',
      highEn: 'Higher LDL raises long-term cardiovascular risk. Your target depends on your other risk factors.', highAr: 'ارتفاع LDL بيزود خطر القلب على المدى الطويل. هدفك بيعتمد على عوامل الخطر التانية.'),
  Term('hdl', ['hdl', 'hdl cholesterol', 'good cholesterol', 'الكوليسترول النافع', 'الكوليسترول الجيد'], 'HDL cholesterol', 'الكوليسترول النافع HDL', 'mg/dL', 'above 40 (men), above 50 (women)',
      'Often called "good" cholesterol. It helps remove cholesterol from blood vessels.', 'بيتسمى الكوليسترول النافع. بيساعد في إزالة الكوليسترول من الأوعية.',
      lowEn: 'Low HDL is linked with higher heart risk. Activity and not smoking help.', lowAr: 'انخفاض HDL مرتبط بخطر قلب أعلى. النشاط وعدم التدخين بيساعدوا.'),
  Term('tg', ['triglycerides', 'triglyceride', 'tg', 'الدهون الثلاثية', 'دهون ثلاثية'], 'Triglycerides', 'الدهون الثلاثية', 'mg/dL', 'below 150',
      'A type of fat in the blood. Rises after meals, so fasting samples are preferred.', 'نوع من الدهون في الدم. بيزيد بعد الأكل فبيفضل التحليل صايم.',
      highEn: 'Can rise with sugary or fatty diet, alcohol, obesity, diabetes or some medicines.', highAr: 'ممكن يزيد مع الأكل السكري أو الدهني أو الكحول أو السمنة أو السكري أو بعض الأدوية.'),
  Term('crea', ['creatinine', 'serum creatinine', 'الكرياتينين', 'كرياتينين'], 'Creatinine', 'الكرياتينين', 'mg/dL', 'about 0.6 to 1.3 (depends on muscle mass and sex)',
      'A waste product filtered by the kidneys. Used with age and sex to estimate kidney function.', 'ناتج فضلات بتفلتره الكلى. بيتستخدم مع العمر والجنس لتقدير وظائف الكلى.',
      highEn: 'May point to reduced kidney filtering, dehydration, or certain medicines. A doctor interprets it with other tests.', highAr: 'ممكن يشير لضعف ترشيح الكلى أو الجفاف أو بعض الأدوية. الطبيب بيفسره مع تحاليل تانية.'),
  Term('urea', ['urea', 'bun', 'blood urea nitrogen', 'اليوريا', 'يوريا'], 'Urea / BUN', 'اليوريا', 'mg/dL', 'urea about 15 to 45; BUN about 7 to 20',
      'Another waste product handled by the kidneys. Also affected by protein intake and hydration.', 'ناتج فضلات تاني بتتعامل معاه الكلى. بيتأثر كمان بالبروتين والسوائل.'),
  Term('alt', ['alt', 'sgpt', 'alanine aminotransferase', 'إنزيم الكبد', 'انزيمات الكبد'], 'ALT (liver enzyme)', 'ALT (إنزيم الكبد)', 'U/L', 'about 7 to 56 (varies by lab)',
      'An enzyme mostly in the liver. Rises when liver cells are irritated.', 'إنزيم موجود أغلبه في الكبد. بيزيد لما خلايا الكبد تتهيج.',
      highEn: 'Seen with fatty liver, viral hepatitis, some medicines, alcohol and more. Needs a doctor to sort out.', highAr: 'بيظهر مع الكبد الدهني والالتهاب الكبدي الفيروسي وبعض الأدوية والكحول وغيرها. محتاج طبيب.'),
  Term('ast', ['ast', 'sgot', 'aspartate aminotransferase'], 'AST (liver enzyme)', 'AST (إنزيم الكبد)', 'U/L', 'about 10 to 40 (varies by lab)',
      'An enzyme found in liver, muscle and heart.', 'إنزيم موجود في الكبد والعضلات والقلب.',
      highEn: 'Can rise with liver irritation or muscle injury, including hard exercise.', highAr: 'ممكن يزيد مع تهيج الكبد أو إصابة العضلات بما فيها الرياضة العنيفة.'),
  Term('bil', ['bilirubin', 'total bilirubin', 'البيليروبين', 'بيليروبين'], 'Bilirubin', 'البيليروبين', 'mg/dL', 'total about 0.1 to 1.2',
      'A yellow pigment made when red cells break down; the liver clears it.', 'صبغة صفراء بتتكون لما كرات الدم الحمراء بتتكسر، والكبد بيخلص منها.',
      highEn: 'High levels cause yellow skin or eyes (jaundice). Causes range from harmless to liver or bile duct problems.', highAr: 'الارتفاع بيسبب اصفرار الجلد والعينين. الأسباب من بسيطة لمشاكل في الكبد أو القنوات المرارية.'),
  Term('alb', ['albumin', 'الألبومين', 'البومين', 'ألبومين'], 'Albumin', 'الألبومين', 'g/dL', 'about 3.5 to 5.0',
      'The main protein in blood made by the liver.', 'البروتين الرئيسي في الدم وبيتصنع في الكبد.',
      lowEn: 'Can be low with liver or kidney disease, poor nutrition or long illness.', lowAr: 'ممكن يقل مع أمراض الكبد أو الكلى أو سوء التغذية أو مرض طويل.'),
  Term('tsh', ['tsh', 'thyroid stimulating hormone', 'الغدة الدرقية', 'هرمون الغدة الدرقية', 'تي اس اتش'], 'TSH (thyroid)', 'TSH (الغدة الدرقية)', 'mIU/L', 'about 0.4 to 4.0',
      'A pituitary hormone that tells the thyroid how much to work. It is the usual first thyroid test.', 'هرمون من الغدة النخامية بيقول للدرقية تشتغل قد إيه. هو أول تحليل للدرقية عادة.',
      highEn: 'A high TSH often goes with an underactive thyroid. A doctor confirms with other tests.', highAr: 'ارتفاع TSH غالبا بيصاحب كسل الغدة الدرقية. الطبيب بيأكد بتحاليل تانية.',
      lowEn: 'A low TSH often goes with an overactive thyroid or too much thyroid medicine.', lowAr: 'انخفاض TSH غالبا بيصاحب نشاط زايد للدرقية أو زيادة جرعة دوا الدرقية.'),
  Term('vitd', ['vitamin d', '25-oh vitamin d', '25 hydroxy vitamin d', 'فيتامين د', 'فيتامين دال'], 'Vitamin D (25-OH)', 'فيتامين د', 'ng/mL', 'about 30 to 100; below 20 is often called deficient',
      'Helps the body absorb calcium and keep bones healthy. Made in skin from sunlight.', 'بيساعد الجسم يمتص الكالسيوم ويحافظ على العظام. بيتصنع في الجلد من الشمس.',
      lowEn: 'Common, including in sunny countries. Your doctor chooses the supplement dose; do not self-dose high amounts.', lowAr: 'شائع حتى في البلاد المشمسة. الطبيب بيحدد جرعة المكمل، ماتاخدش جرعات عالية من نفسك.'),
  Term('b12', ['vitamin b12', 'b12', 'cobalamin', 'فيتامين ب12', 'فيتامين b12'], 'Vitamin B12', 'فيتامين ب12', 'pg/mL', 'about 200 to 900',
      'Needed for nerves and red blood cells.', 'مهم للأعصاب وكرات الدم الحمراء.',
      lowEn: 'Low levels can cause anemia and tingling. Causes include diet, absorption problems and some medicines like metformin.', lowAr: 'النقص ممكن يسبب أنيميا وتنميل. من أسبابه الغذاء ومشاكل الامتصاص وبعض الأدوية زي الميتفورمين.'),
  Term('ferr', ['ferritin', 'الفيريتين', 'فيريتين'], 'Ferritin', 'الفيريتين', 'ng/mL', 'about 20 to 250 (men), 10 to 120 (women)',
      'Reflects the body\'s iron stores.', 'بيعكس مخزون الحديد في الجسم.',
      lowEn: 'Low ferritin usually means low iron stores.', lowAr: 'انخفاضه معناه غالبا مخزون حديد قليل.',
      highEn: 'Can be high with inflammation, liver disease or iron overload.', highAr: 'ممكن يزيد مع الالتهاب أو أمراض الكبد أو زيادة الحديد.'),
  Term('iron', ['iron', 'serum iron', 'الحديد'], 'Serum iron', 'الحديد', 'µg/dL', 'about 60 to 170 (varies)', 'Iron in the blood now. It varies during the day and with meals.', 'الحديد في الدم وقت التحليل. بيتغير خلال اليوم ومع الأكل.'),
  Term('na', ['sodium', 'na', 'الصوديوم', 'صوديوم'], 'Sodium', 'الصوديوم', 'mmol/L', 'about 135 to 145',
      'A salt mineral that controls water balance.', 'معدن ملحي بيتحكم في توازن الماء.',
      lowEn: 'Low sodium can cause confusion or weakness; some cases are urgent.', lowAr: 'نقص الصوديوم ممكن يسبب تشوش أو ضعف، وبعض الحالات عاجلة.'),
  Term('k', ['potassium', 'الپوتاسيوم', 'البوتاسيوم', 'بوتاسيوم'], 'Potassium', 'البوتاسيوم', 'mmol/L', 'about 3.5 to 5.0',
      'A mineral important for heart rhythm and muscles.', 'معدن مهم لانتظام القلب والعضلات.',
      highEn: 'High or very low potassium can affect the heart rhythm and needs prompt medical advice.', highAr: 'ارتفاع أو انخفاض شديد في البوتاسيوم ممكن يؤثر على نظم القلب ومحتاج استشارة سريعة.'),
  Term('ca', ['calcium', 'الكالسيوم', 'كالسيوم'], 'Calcium', 'الكالسيوم', 'mg/dL', 'about 8.5 to 10.5', 'Mineral for bones, nerves and muscles.', 'معدن للعظام والأعصاب والعضلات.'),
  Term('crp', ['crp', 'c-reactive protein', 'c reactive protein', 'بروتين سي التفاعلي', 'سي ار بي'], 'CRP', 'CRP (بروتين الالتهاب)', 'mg/L', 'below about 10 (many labs use below 5); lab-specific',
      'A protein that rises with inflammation or infection. It does not say where the inflammation is.', 'بروتين بيرتفع مع الالتهاب أو العدوى. مابيحددش مكان الالتهاب.'),
  Term('esr', ['esr', 'sed rate', 'سرعة الترسيب'], 'ESR', 'سرعة الترسيب ESR', 'mm/h', 'about 0 to 20 (varies with age and sex)',
      'Another general marker of inflammation. Non-specific.', 'مؤشر عام تاني للالتهاب. غير نوعي.'),
  Term('ua', ['uric acid', 'urate', 'حمض اليوريك', 'اليوريك'], 'Uric acid', 'حمض اليوريك', 'mg/dL', 'about 3.5 to 7.2 (men), 2.5 to 6 (women)',
      'A waste product. High levels can form crystals in joints (gout).', 'ناتج فضلات. الارتفاع ممكن يكون بلورات في المفاصل (النقرس).'),
  Term('inr', ['inr', 'prothrombin time', 'pt'], 'INR / PT', 'INR / زمن البروثرومبين', 'ratio', 'about 0.8 to 1.2 if not on warfarin',
      'Measures how fast blood clots. Used to monitor warfarin.', 'بيقيس سرعة تجلط الدم. بيتستخدم لمتابعة الوارفارين.'),
  Term('bp', ['blood pressure', 'bp', 'ضغط الدم', 'الضغط'], 'Blood pressure', 'ضغط الدم', 'mmHg', 'about 90/60 to 120/80 at rest; 140/90 or more on repeat visits is considered high',
      'Force of blood on artery walls: top number (systolic) when the heart beats, bottom (diastolic) between beats.', 'قوة الدم على جدران الشرايين: الرقم الأعلى (الانقباضي) وقت نبض القلب والأدنى (الانبساطي) بين النبضات.',
      highEn: 'Long-term high blood pressure raises risk of stroke, heart and kidney disease, often with no symptoms. Measure seated and rested.', highAr: 'ارتفاع الضغط لفترة طويلة بيزود خطر الجلطات وأمراض القلب والكلى، غالبا من غير أعراض. قيس وأنت جالس ومرتاح.'),
  Term('hr', ['heart rate', 'pulse', 'نبض', 'معدل ضربات القلب', 'النبض'], 'Resting heart rate', 'معدل النبض', 'bpm', 'about 60 to 100 at rest',
      'Beats per minute. Athletes are often lower.', 'عدد النبضات في الدقيقة. الرياضيين غالبا أقل.'),
  // Procedures
  Term('ecg', ['ecg', 'ekg', 'electrocardiogram', 'رسم القلب', 'رسم قلب'], 'ECG (heart tracing)', 'رسم القلب', '', '',
      'A painless test: stickers on the chest record the heart\'s electrical activity for a minute or so.', 'فحص مش مؤلم: لزقات على الصدر بتسجل كهربية القلب لحوالي دقيقة.'),
  Term('xray', ['x-ray', 'xray', 'أشعة عادية', 'اشعة'], 'X-ray', 'الأشعة السينية', '', '',
      'A quick image using a small dose of radiation, good for bones and chest. Tell staff if you might be pregnant.', 'صورة سريعة بجرعة إشعاع صغيرة، مناسبة للعظام والصدر. قول للفني لو احتمال تكوني حامل.'),
  Term('ct', ['ct', 'ct scan', 'cat scan', 'أشعة مقطعية', 'مقطعية'], 'CT scan', 'الأشعة المقطعية', '', '',
      'Many X-ray images combined into slices. Sometimes uses contrast dye; tell staff about allergies and kidney problems.', 'صور أشعة كتير مجمعة في شرائح. أحيانا بصبغة؛ قول للفني عن أي حساسية أو مشاكل كلى.'),
  Term('mri', ['mri', 'magnetic resonance', 'رنين مغناطيسي', 'الرنين'], 'MRI', 'الرنين المغناطيسي', '', '',
      'Detailed images using a strong magnet and radio waves, no radiation. It is loud and you must lie still. Tell staff about metal implants or a pacemaker.', 'صور تفصيلية بمغناطيس قوي وموجات راديو، من غير إشعاع. صوته عالي ولازم تثبت. قول عن أي معادن مزروعة أو منظم قلب.'),
  Term('us', ['ultrasound', 'sonar', 'سونار', 'موجات صوتية'], 'Ultrasound', 'السونار', '', '',
      'Sound waves make live images, no radiation. Often asked to arrive with a full bladder for pelvic scans.', 'موجات صوتية بتعمل صورة حية من غير إشعاع. أحيانا بيطلبوا مثانة ممتلئة لسونار الحوض.'),
  Term('endo', ['endoscopy', 'gastroscopy', 'منظار', 'منظار المعدة'], 'Endoscopy', 'المنظار', '', '',
      'A thin camera tube looks inside the stomach or bowel, usually after fasting and with sedation. Your doctor explains the prep and risks.', 'أنبوبة رفيعة بكاميرا بتشوف جوه المعدة أو الأمعاء، غالبا بعد صيام ومع مهدئ. الطبيب بيشرح التحضير والمخاطر.'),
  Term('bx', ['biopsy', 'خزعة', 'عينة'], 'Biopsy', 'الخزعة', '', '',
      'A small tissue sample checked under a microscope. A biopsy is taken to find out, not because the result is already known.', 'عينة صغيرة من نسيج بتتفحص تحت الميكروسكوب. بتتاخد عشان نعرف، مش معناها إن النتيجة معروفة.'),
];

String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[أإآ]'), 'ا').replaceAll('ة', 'ه').replaceAll('ى', 'ي').trim();

Term? findTerm(String text) {
  final t = norm(text);
  Term? best;
  var bestLen = 0;
  for (final g in glossary) {
    for (final n in g.names) {
      final nn = norm(n);
      if (nn.length < 2) continue;
      final hit = nn.length <= 3 ? RegExp('(^|[^a-z0-9])${RegExp.escape(nn)}(\$|[^a-z0-9])').hasMatch(t) : t.contains(nn);
      if (hit && nn.length > bestLen) { best = g; bestLen = nn.length; }
    }
  }
  return best;
}
