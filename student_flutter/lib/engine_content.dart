part of 'engine.dart';

// Localized labels and sources mirror app/js/engine.js.

const List<JsonMap> _schemes = [
  {
    "id": "pudhumai",
    "name": {"ta": "புதுமைப் பெண் திட்டம்", "en": "Pudhumai Penn"},
    "by": "Govt of Tamil Nadu",
    "when": "entry",
    "benefit": {
      "ta": "பட்டம், டிப்ளமோ அல்லது ITI படிக்கும்போது மாதம் ₹1,000",
      "en": "₹1,000 a month during a degree, diploma or ITI",
    },
    "checks": [
      {
        "code": "gender in [girl, third]",
        "label": {
          "ta": "மாணவி அல்லது மூன்றாம் பாலினத்தவர்",
          "en": "girl or third-gender student",
        },
      },
      {
        "code": "school in [govt, aided] && since_class6",
        "label": {
          "ta": "6 முதல் 12 வரை அரசு அல்லது அரசு உதவி பெறும் பள்ளியில் படிப்பு",
          "en": "Class 6 to 12 in a government or government-aided school",
        },
        "future": {
          "ta": "12ஆம் வகுப்பு வரை இதே வகைப் பள்ளியில் படி",
          "en": "keep studying in the same kind of school till Class 12",
        },
      },
    ],
    "docs": ["aadhaar", "bank"],
    "source": {
      "label": "Deccan Herald (2022); The News Minute (Dec 2024 extension)",
      "url": "https://www.thenewsminute.com/tamil-nadu/stalin-to-inaugurate-extension-of-pudhumai-penn-scheme-for-school-girls",
    },
  },
  {
    "id": "pudhalvan",
    "name": {"ta": "தமிழ்ப் புதல்வன் திட்டம்", "en": "Tamil Pudhalvan"},
    "by": "Govt of Tamil Nadu",
    "when": "entry",
    "benefit": {
      "ta": "உயர்கல்வி படிக்கும்போது மாதம் ₹1,000",
      "en": "₹1,000 a month during higher education",
    },
    "checks": [
      {
        "code": "gender in [boy, third]",
        "label": {
          "ta": "மாணவர் அல்லது மூன்றாம் பாலினத்தவர்",
          "en": "boy or third-gender student",
        },
      },
      {
        "code": "school in [govt, aided] && since_class6",
        "label": {
          "ta": "6 முதல் 12 வரை அரசு அல்லது அரசு உதவி பெறும் பள்ளியில் படிப்பு",
          "en": "Class 6 to 12 in a government or government-aided school",
        },
        "future": {
          "ta": "12ஆம் வகுப்பு வரை இதே வகைப் பள்ளியில் படி",
          "en": "keep studying in the same kind of school till Class 12",
        },
      },
      {
        "code": "medium == tamil",
        "label": {
          "ta": "தமிழ் வழியில் படிப்பு",
          "en": "studied in Tamil medium",
        },
      },
    ],
    "docs": ["aadhaar", "bank"],
    "source": {
      "label": "DT Next, Aug 2024",
      "url": "https://www.dtnext.in/news/tamilnadu/cm-stalin-inaugurates-tamil-puthalvan-scheme-rs-1000-monthly-aid-to-be-given-to-college-boys-798766",
    },
  },
  {
    "id": "quota75",
    "name": {
      "ta": "அரசுப் பள்ளி மாணவர்களுக்கு 7.5% இட ஒதுக்கீடு",
      "en": "7.5% seats for government school students",
    },
    "by": "Govt of Tamil Nadu",
    "when": "entry",
    "benefit": {
      "ta": "பொறியியல், மருத்துவம் போன்ற படிப்புகளில் 7.5% இடங்கள், கல்விக் கட்டண விலக்குடன்",
      "en": "7.5% of seats in engineering, medicine and other professional courses, with a tuition fee waiver",
    },
    "checks": [
      {
        "code": "school == govt && since_class6",
        "label": {
          "ta": "6 முதல் 12 வரை அரசுப் பள்ளியில் படிப்பு",
          "en": "Class 6 to 12 in a government school",
        },
        "future": {
          "ta": "12ஆம் வகுப்பு வரை இதே வகைப் பள்ளியில் படி",
          "en": "keep studying in the same kind of school till Class 12",
        },
      },
      {
        "code": "course.professional",
        "label": {
          "ta": "பொறியியல், மருத்துவம் போன்ற தொழில்முறைப் படிப்பு",
          "en": "a professional course such as engineering or medicine",
        },
        "ifText": {
          "ta": "பொறியியல் அல்லது மருத்துவம் தேர்ந்தால்",
          "en": "if you choose engineering or medicine",
        },
      },
    ],
    "docs": [],
    "source": {
      "label": "Directorate of Technical Education, Tamil Nadu",
      "url": "https://dte.tn.gov.in/reservation-scheme",
    },
  },
  {
    "id": "firstgrad",
    "name": {
      "ta": "முதல் பட்டதாரி கல்விக் கட்டணச் சலுகை",
      "en": "First graduate tuition fee concession",
    },
    "by": "Govt of Tamil Nadu",
    "when": "entry",
    "benefit": {
      "ta": "ஒற்றைச் சாளரக் கலந்தாய்வு மூலம் பொறியியலில் சேரும் முதல் தலைமுறைப் பட்டதாரிகளுக்கு ஆண்டுக்கு ₹27,500 வரை",
      "en": "Up to ₹27,500 a year off tuition for first-generation graduates who join engineering through counselling",
    },
    "checks": [
      {
        "code": "first_graduate == true",
        "label": {
          "ta": "குடும்பத்தில் முதல் பட்டதாரி",
          "en": "first graduate in the family",
        },
      },
      {
        "code": "course == engineering (single-window counselling)",
        "label": {
          "ta": "கலந்தாய்வு மூலம் பொறியியல் சேர்க்கை",
          "en": "engineering admission through single-window counselling",
        },
        "ifText": {
          "ta": "பொறியியல் தேர்ந்தால்",
          "en": "if you choose engineering",
        },
      },
    ],
    "docs": [],
    "source": {
      "label": "Directorate of Technical Education, Tamil Nadu",
      "url": "https://dte.tn.gov.in/schemes-engineering-students",
    },
  },
  {
    "id": "csss",
    "name": {
      "ta": "மத்திய கல்லூரி உதவித்தொகை (CSSS)",
      "en": "Central Sector Scholarship (CSSS)",
    },
    "by": "Govt of India",
    "when": "entry",
    "benefit": {
      "ta": "பட்டப் படிப்பின் முதல் மூன்று ஆண்டுகளுக்கு ஆண்டுக்கு ₹12,000",
      "en": "₹12,000 a year for the first three years of a degree",
    },
    "checks": [
      {
        "code": "class12_percentile > 80",
        "label": {
          "ta": "+2 மதிப்பெண் வாரியத்தின் முதல் 20%-க்குள்",
          "en": "Class 12 marks in your board’s top 20%",
        },
        "future": {
          "ta": "+2 மதிப்பெண் முதல் 20%-க்குள் வந்தால்",
          "en": "if your Class 12 marks are in the top 20%",
        },
      },
      {
        "code": "family_income <= 4.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹4.5 லட்சத்துக்குள்",
          "en": "family income up to ₹4.5 lakh",
        },
      },
      {
        "code": "course.kind == degree (regular)",
        "label": {
          "ta": "நேரடி பட்டப் படிப்பு (டிப்ளமோ இல்லை)",
          "en": "a regular degree, not a diploma",
        },
        "ifText": {
          "ta": "பட்டப் படிப்பு தேர்ந்தால்",
          "en": "if you choose a degree",
        },
      },
    ],
    "docs": ["income", "aadhaar", "bank"],
    "source": {
      "label": "National Scholarship Portal, CSSS FAQ",
      "url": "https://scholarships.gov.in/public/schemeGuidelines/FAQ_DOHE_CSSS.pdf",
    },
  },
  {
    "id": "pragati",
    "name": {
      "ta": "AICTE பிரகதி உதவித்தொகை",
      "en": "AICTE Pragati scholarship",
    },
    "by": "AICTE, Govt of India",
    "when": "entry",
    "benefit": {
      "ta": "கட்டணத்துக்கு ₹30,000 வரை, மேலும் 10 மாதங்களுக்கு மாதம் ₹2,000",
      "en": "Up to ₹30,000 for fees, plus ₹2,000 a month for 10 months",
    },
    "checks": [
      {
        "code": "gender == girl",
        "label": {"ta": "மாணவி", "en": "girl student"},
      },
      {
        "code": "family_income <= 8 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹8 லட்சத்துக்குள்",
          "en": "family income up to ₹8 lakh",
        },
      },
      {
        "code": "course.aicte_technical && first_year",
        "label": {
          "ta": "AICTE அங்கீகாரம் பெற்ற தொழில்நுட்ப டிப்ளமோ அல்லது பட்டம்",
          "en": "an AICTE-approved technical diploma or degree",
        },
        "ifText": {
          "ta": "தொழில்நுட்ப டிப்ளமோ அல்லது பட்டம் தேர்ந்தால்",
          "en": "if you choose a technical diploma or degree",
        },
      },
    ],
    "docs": ["income", "aadhaar", "bank"],
    "source": {
      "label": "AICTE Pragati guidelines",
      "url": "https://aicte.gov.in/sites/default/files/pragatisaksham.pdf",
    },
  },
  {
    "id": "yasasvi_pre",
    "name": {
      "ta": "PM யசஸ்வி: 9, 10ஆம் வகுப்பு உதவித்தொகை",
      "en": "PM YASASVI pre-matric (OBC, EBC, DNT)",
    },
    "by": "Govt of India",
    "when": "9-10",
    "benefit": {
      "ta": "9, 10ஆம் வகுப்பில் ஆண்டுக்கு ₹4,000",
      "en": "₹4,000 a year in Class 9 and 10",
    },
    "checks": [
      {
        "code": "community in OBC/DNT",
        "label": {
          "ta": "OBC அல்லது சீர்மரபினர் (DNT) சமூகம்",
          "en": "OBC or DNT community",
        },
      },
      {
        "code": "family_income <= 2.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹2.5 லட்சத்துக்குள்",
          "en": "family income up to ₹2.5 lakh",
        },
      },
      {
        "code": "school == govt",
        "label": {
          "ta": "அரசுப் பள்ளியில் படிப்பு",
          "en": "studying in a government school",
        },
      },
    ],
    "docs": ["income", "community", "aadhaar", "bank"],
    "source": {
      "label": "PIB backgrounder, Oct 2024",
      "url": "https://static.pib.gov.in/WriteReadData/specificdocs/documents/2024/oct/doc20241023421901.pdf",
    },
  },
  {
    "id": "yasasvi_post",
    "name": {
      "ta": "PM யசஸ்வி: 10-க்குப் பிந்தைய உதவித்தொகை",
      "en": "PM YASASVI post-matric (OBC, EBC, DNT)",
    },
    "by": "Govt of India",
    "when": "11+",
    "benefit": {
      "ta": "10ஆம் வகுப்புக்குப் பின் ஆண்டுக்கு ₹5,000 முதல் ₹20,000",
      "en": "₹5,000 to ₹20,000 a year after Class 10",
    },
    "checks": [
      {
        "code": "community in OBC/DNT",
        "label": {
          "ta": "OBC அல்லது சீர்மரபினர் (DNT) சமூகம்",
          "en": "OBC or DNT community",
        },
      },
      {
        "code": "family_income <= 2.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹2.5 லட்சத்துக்குள்",
          "en": "family income up to ₹2.5 lakh",
        },
      },
    ],
    "docs": ["income", "community", "aadhaar", "bank"],
    "source": {
      "label": "PIB backgrounder, Oct 2024",
      "url": "https://static.pib.gov.in/WriteReadData/specificdocs/documents/2024/oct/doc20241023421901.pdf",
    },
  },
  {
    "id": "sc_pre",
    "name": {
      "ta": "SC மாணவர்களுக்கான 9, 10ஆம் வகுப்பு உதவித்தொகை",
      "en": "Pre-matric scholarship for SC students",
    },
    "by": "Govt of India",
    "when": "9-10",
    "benefit": {
      "ta": "9, 10ஆம் வகுப்பில் ஆண்டு உதவித்தொகை",
      "en": "A yearly scholarship in Class 9 and 10",
    },
    "checks": [
      {
        "code": "community == SC",
        "label": {"ta": "SC சமூகம்", "en": "SC community"},
      },
      {
        "code": "family_income <= 2.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹2.5 லட்சத்துக்குள்",
          "en": "family income up to ₹2.5 lakh",
        },
      },
    ],
    "docs": ["income", "community", "aadhaar", "bank"],
    "source": {
      "label": "Ministry of Social Justice & Empowerment",
      "url": "https://socialjustice.gov.in/schemes/23",
    },
  },
  {
    "id": "sc_post",
    "name": {
      "ta": "SC மாணவர்களுக்கான 10-க்குப் பிந்தைய உதவித்தொகை",
      "en": "Post-matric scholarship for SC students",
    },
    "by": "Govt of India",
    "when": "11+",
    "benefit": {
      "ta": "11ஆம் வகுப்பு முதல் கட்டணமும் ஆண்டு உதவியும்",
      "en": "Fees and a yearly allowance from Class 11 onwards",
    },
    "checks": [
      {
        "code": "community == SC",
        "label": {"ta": "SC சமூகம்", "en": "SC community"},
      },
      {
        "code": "family_income <= 2.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹2.5 லட்சத்துக்குள்",
          "en": "family income up to ₹2.5 lakh",
        },
      },
    ],
    "docs": ["income", "community", "aadhaar", "bank"],
    "source": {
      "label": "National Scholarship Portal",
      "url": "https://scholarships.gov.in/",
    },
  },
  {
    "id": "st_post",
    "name": {
      "ta": "ST மாணவர்களுக்கான 10-க்குப் பிந்தைய உதவித்தொகை",
      "en": "Post-matric scholarship for ST students",
    },
    "by": "Govt of India",
    "when": "11+",
    "benefit": {
      "ta": "11ஆம் வகுப்பு முதல் கட்டணமும் ஆண்டு உதவியும்",
      "en": "Fees and a yearly allowance from Class 11 onwards",
    },
    "checks": [
      {
        "code": "community == ST",
        "label": {"ta": "ST சமூகம்", "en": "ST community"},
      },
      {
        "code": "family_income <= 2.5 lakh",
        "label": {
          "ta": "குடும்ப வருமானம் ₹2.5 லட்சத்துக்குள்",
          "en": "family income up to ₹2.5 lakh",
        },
      },
    ],
    "docs": ["income", "community", "aadhaar", "bank"],
    "source": {
      "label": "National Scholarship Portal",
      "url": "https://scholarships.gov.in/",
    },
  },
];

const JsonMap docs = {
  "aadhaar": {
    "name": {"ta": "ஆதார் அட்டை", "en": "Aadhaar card"},
    "how": {
      "ta": "அருகிலுள்ள ஆதார் அல்லது இ-சேவை மையம்",
      "en": "Nearest Aadhaar or e-Sevai centre",
    },
  },
  "bank": {
    "name": {
      "ta": "ஆதாருடன் இணைந்த வங்கிக் கணக்கு",
      "en": "Bank account linked to Aadhaar",
    },
    "how": {
      "ta": "அருகிலுள்ள வங்கி அல்லது அஞ்சலகம் (IPPB)",
      "en": "Nearest bank branch or post office (IPPB)",
    },
  },
  "income": {
    "name": {"ta": "வருமானச் சான்றிதழ்", "en": "Income certificate"},
    "how": {
      "ta": "இ-சேவை மையம் வழியாக வட்டாட்சியர் அலுவலகம்",
      "en": "Taluk office, through the e-Sevai centre",
    },
  },
  "community": {
    "name": {"ta": "சாதிச் சான்றிதழ்", "en": "Community certificate"},
    "how": {
      "ta": "இ-சேவை மையம் வழியாக வட்டாட்சியர் அலுவலகம்",
      "en": "Taluk office, through the e-Sevai centre",
    },
  },
};

const JsonMap _documentTasks = {
  "bank": {
    "ta": "ஆதாருடன் இணைந்த வங்கிக் கணக்கைத் தொடங்கு",
    "en": "Open a bank account linked to Aadhaar",
  },
  "income": {
    "ta": "இ-சேவை மையத்தில் வருமானச் சான்றிதழுக்கு விண்ணப்பி",
    "en": "Apply for an income certificate at the e-Sevai centre",
  },
  "community": {
    "ta": "இ-சேவை மையத்தில் சாதிச் சான்றிதழுக்கு விண்ணப்பி",
    "en": "Apply for a community certificate at the e-Sevai centre",
  },
  "aadhaar": {
    "ta": "ஆதார் அட்டை பதிவு செய்",
    "en": "Get your Aadhaar card made",
  },
};

const JsonMap skillLabels = {
  "numbers": {"ta": "எண்கள், கணக்கு", "en": "Numbers and accounts"},
  "mechanical": {
    "ta": "இயந்திரம், பழுது நீக்குதல்",
    "en": "Machines and repair",
  },
  "electrical": {"ta": "மின்சார வேலை", "en": "Electrical work"},
  "care": {"ta": "பிறரைக் கவனித்தல்", "en": "Caring for people"},
  "people": {"ta": "மக்களுடன் பேசுதல்", "en": "Talking with people"},
  "outdoors": {"ta": "வயல், இயற்கை", "en": "Farms and outdoors"},
  "craft": {"ta": "கைவேலை, வடிவமைப்பு", "en": "Craft and design"},
  "science": {"ta": "அறிவியல்", "en": "Science"},
  "computers": {"ta": "கணினி", "en": "Computers"},
};

const Map<String, String> kavyaAnswers = {
  "home": "accounts",
  "school": "science",
  "style": "help",
};

const JsonMap _class10Exam = {
  "month": {"ta": "மார்ச்–ஏப்ரல்", "en": "Mar–Apr"},
  "year": 2027,
  "certainty": {"ta": "எதிர்பார்ப்பு", "en": "Expected"},
  "title": {
    "ta": "10ஆம் வகுப்புப் பொதுத் தேர்வு",
    "en": "Class 10 public exam",
  },
  "text": {
    "ta": "10ஆம் வகுப்புப் பொதுத் தேர்வு: மார்ச்–ஏப்ரல் 2027 (எதிர்பார்ப்பு)",
    "en": "Class 10 public exam: March to April 2027 (expected)",
  },
};

const JsonMap _after10Application = {
  "month": {"ta": "மே–ஜூன்", "en": "May–June"},
  "certainty": {"ta": "வழக்கமாக", "en": "Usually"},
  "note": {
    "ta": "10ஆம் வகுப்பு முடிவுகளுக்குப் பின்",
    "en": "After Class 10 results",
  },
  "title": {
    "ta": "அரசு ITI அல்லது பாலிடெக்னிக்கில் விண்ணப்பி",
    "en": "Apply to a Government ITI or polytechnic",
  },
  "text": {
    "ta": "10ஆம் வகுப்பு முடிவுகளுக்குப் பின் அரசு ITI / பாலிடெக்னிக்கில் விண்ணப்பி (வழக்கமாக மே–ஜூன்)",
    "en": "Apply to a Government ITI or polytechnic after Class 10 results (usually May to June)",
  },
};

const JsonMap _chooseClass11Group = {
  "month": {"ta": "மே", "en": "May"},
  "certainty": {"ta": "வழக்கமாக", "en": "Usually"},
  "note": {
    "ta": "10ஆம் வகுப்பு முடிவுகளுக்குப் பின்",
    "en": "After Class 10 results",
  },
  "title": {
    "ta": "11ஆம் வகுப்புப் பிரிவைத் தேர்வு செய்",
    "en": "Choose your Class 11 group",
  },
  "text": {
    "ta": "10ஆம் வகுப்பு முடிவுகளுக்குப் பின் 11ஆம் வகுப்புப் பிரிவைத் தேர்வு செய் (வழக்கமாக மே)",
    "en": "Choose your Class 11 group after Class 10 results (usually May)",
  },
};

const JsonMap _after12Application = {
  "month": {"ta": "மே–ஜூன்", "en": "May–June"},
  "certainty": {"ta": "வழக்கமாக", "en": "Usually"},
  "note": {
    "ta": "12ஆம் வகுப்பு முடிவுகளுக்குப் பின்",
    "en": "After Class 12 results",
  },
  "title": {"ta": "படிப்புக்கு விண்ணப்பி", "en": "Apply for your course"},
  "text": {
    "ta": "+2 முடிவுகளுக்குப் பின் விண்ணப்பி (வழக்கமாக மே–ஜூன்)",
    "en": "Apply after Class 12 results (usually May to June)",
  },
};

const JsonMap _scholarshipApplication = {
  "month": {"ta": "தேதி இல்லை", "en": "No date"},
  "note": {
    "ta": "விண்ணப்பம் திறக்கும்போது நினைவூட்டல் வரும்",
    "en": "A reminder appears when applications open",
  },
  "title": {"ta": "உதவித்தொகை விண்ணப்பம்", "en": "Scholarship applications"},
  "text": {
    "ta": "உதவித்தொகை விண்ணப்பம் திறந்ததும் நினைவூட்டல் வரும்",
    "en": "You get a reminder when scholarship applications open",
  },
};
