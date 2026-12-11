final Map<String, int> countryPhoneLengths = {
  '+966': 9, // Saudi Arabia
  '+971': 9, // UAE
  '+965': 8, // Kuwait
  '+974': 8, // Qatar
  '+973': 8, // Bahrain
  '+968': 8, // Oman
  '+962': 9, // Jordan
  '+20': 10, // Egypt
  '+961': 8, // Lebanon
  '+1': 10, // USA/Canada
  '+44': 10, // UK
  '+33': 9, // France
  '+49': 11, // Germany
  '+39': 10, // Italy
  '+34': 9, // Spain
  '+7': 10, // Russia
  '+81': 10, // Japan
  '+86': 11, // China
  '+91': 10, // India
  '+55': 11, // Brazil
  '+52': 10, // Mexico
  '+61': 9, // Australia
  '+64': 9, // New Zealand
  '+27': 9, // South Africa
  '+90': 10, // Turkey
  '+30': 10, // Greece
  '+31': 9, // Netherlands
  '+32': 9, // Belgium
  '+36': 9, // Hungary
  '+40': 9, // Romania
  '+41': 9, // Switzerland
  '+43': 10, // Austria
  '+45': 8, // Denmark
  '+46': 9, // Sweden
  '+47': 8, // Norway
  '+48': 9, // Poland
  '+51': 9, // Peru
  '+54': 10, // Argentina
  '+56': 9, // Chile
  '+57': 10, // Colombia
  '+58': 10, // Venezuela
  '+60': 9, // Malaysia
  '+62': 10, // Indonesia
  '+63': 10, // Philippines
  '+65': 8, // Singapore
  '+66': 9, // Thailand
  '+82': 10, // South Korea
  '+84': 9, // Vietnam
  '+92': 10, // Pakistan
  '+93': 9, // Afghanistan
  '+94': 9, // Sri Lanka
  '+95': 9, // Myanmar
  '+98': 10, // Iran
  '+212': 9, // Morocco
  '+213': 9, // Algeria
  '+216': 8, // Tunisia
  '+218': 9, // Libya
  '+220': 7, // Gambia
  '+221': 9, // Senegal
  '+222': 8, // Mauritania
  '+223': 8, // Mali
  '+224': 9, // Guinea
  '+225': 8, // Côte d'Ivoire
  '+226': 8, // Burkina Faso
  '+227': 8, // Niger
  '+228': 8, // Togo
  '+229': 8, // Benin
  '+230': 8, // Mauritius
  '+231': 8, // Liberia
  '+232': 8, // Sierra Leone
  '+233': 9, // Ghana
  '+234': 10, // Nigeria
  '+235': 8, // Chad
  '+236': 8, // Central African Republic
  '+237': 9, // Cameroon
  '+238': 7, // Cape Verde
  '+239': 7, // São Tomé and Príncipe
  '+240': 9, // Equatorial Guinea
  '+241': 8, // Gabon
  '+242': 9, // Congo
  '+243': 9, // Democratic Republic of the Congo
  '+244': 9, // Angola
  '+245': 7, // Guinea-Bissau
  '+246': 7, // British Indian Ocean Territory
  '+248': 7, // Seychelles
  '+249': 9, // Sudan
  '+250': 9, // Rwanda
  '+251': 9, // Ethiopia
  '+252': 8, // Somalia
  '+253': 8, // Djibouti
  '+254': 9, // Kenya
  '+255': 9, // Tanzania
  '+256': 9, // Uganda
  '+257': 8, // Burundi
  '+258': 9, // Mozambique
  '+260': 9, // Zambia
  '+261': 9, // Madagascar
  '+262': 9, // Réunion
  '+263': 9, // Zimbabwe
  '+264': 9, // Namibia
  '+265': 9, // Malawi
  '+266': 8, // Lesotho
  '+267': 8, // Botswana
  '+268': 8, // Eswatini
  '+269': 7, // Comoros
  '+290': 4, // Saint Helena
  '+291': 7, // Eritrea
  '+297': 7, // Aruba
  '+298': 6, // Faroe Islands
  '+299': 6, // Greenland
  '+350': 8, // Gibraltar
  '+351': 9, // Portugal
  '+352': 9, // Luxembourg
  '+353': 9, // Ireland
  '+354': 7, // Iceland
  '+355': 9, // Albania
  '+356': 8, // Malta
  '+357': 8, // Cyprus
  '+358': 10, // Finland
  '+359': 9, // Bulgaria
  '+370': 8, // Lithuania
  '+371': 8, // Latvia
  '+372': 8, // Estonia
  '+373': 8, // Moldova
  '+374': 8, // Armenia
  '+375': 9, // Belarus
  '+376': 6, // Andorra
  '+377': 8, // Monaco
  '+378': 10, // San Marino
  '+379': 12, // Vatican City
  '+380': 9, // Ukraine
  '+381': 9, // Serbia
  '+382': 8, // Montenegro
  '+383': 8, // Kosovo
  '+385': 9, // Croatia
  '+386': 8, // Slovenia
  '+387': 8, // Bosnia and Herzegovina
  '+389': 8, // North Macedonia
  '+420': 9, // Czech Republic
  '+421': 9, // Slovakia
  '+423': 7, // Liechtenstein
  '+500': 5, // Falkland Islands
  '+501': 7, // Belize
  '+502': 8, // Guatemala
  '+503': 8, // El Salvador
  '+504': 8, // Honduras
  '+505': 8, // Nicaragua
  '+506': 8, // Costa Rica
  '+507': 8, // Panama
  '+508': 6, // Saint Pierre and Miquelon
  '+509': 8, // Haiti
  '+590': 9, // Guadeloupe
  '+591': 8, // Bolivia
  '+592': 7, // Guyana
  '+593': 9, // Ecuador
  '+594': 9, // French Guiana
  '+595': 9, // Paraguay
  '+596': 9, // Martinique
  '+597': 7, // Suriname
  '+598': 8, // Uruguay
  '+599': 7, // Curaçao
  '+670': 8, // East Timor
  '+672': 6, // Norfolk Island
  '+673': 7, // Brunei
  '+674': 7, // Nauru
  '+675': 8, // Papua New Guinea
  '+676': 7, // Tonga
  '+677': 7, // Solomon Islands
  '+678': 7, // Vanuatu
  '+679': 7, // Fiji
  '+680': 7, // Palau
  '+681': 6, // Wallis and Futuna
  '+682': 5, // Cook Islands
  '+683': 4, // Niue
  '+685': 7, // Samoa
  '+686': 8, // Kiribati
  '+687': 6, // New Caledonia
  '+688': 5, // Tuvalu
  '+689': 8, // French Polynesia
  '+690': 4, // Tokelau
  '+691': 7, // Micronesia
  '+692': 7, // Marshall Islands
  '+850': 10, // North Korea
  '+852': 8, // Hong Kong
  '+853': 8, // Macau
  '+855': 9, // Cambodia
  '+856': 10, // Laos
  '+880': 10, // Bangladesh
  '+886': 9, // Taiwan
  '+960': 7, // Maldives
  '+963': 9, // Syria
  '+964': 10, // Iraq
  '+967': 9, // Yemen
  '+970': 9, // Palestine
  '+972': 9, // Israel
  '+975': 8, // Bhutan
  '+976': 8, // Mongolia
  '+977': 10, // Nepal
  '+992': 9, // Tajikistan
  '+993': 8, // Turkmenistan
  '+994': 9, // Azerbaijan
  '+995': 9, // Georgia
  '+996': 9, // Kyrgyzstan
  '+998': 9, // Uzbekistan
};

/// Flag to disable phone validation for testing purposes
bool _isPhoneValidationDisabled = false;

/// Toggle phone validation for testing
void togglePhoneValidation() {
  _isPhoneValidationDisabled = !_isPhoneValidationDisabled;
}

/// Check if phone validation is currently disabled
bool isPhoneValidationDisabled() {
  return _isPhoneValidationDisabled;
}

/// Validates a phone number based on the country code
///
/// [value] - The phone number to validate
/// [countryCode] - The country code (e.g., '+966')
///
/// Returns an error message if validation fails, null otherwise
String? validatePhoneNumber(String? value, String countryCode) {
  // Skip validation if disabled for testing
  if (_isPhoneValidationDisabled) {
    return null;
  }

  if (value == null || value.isEmpty) {
    return 'حقل رقم الهاتف يجب أن لا يكون فارغاً';
  }

  if (countryCode.isEmpty) {
    return 'يرجى اختيار رمز البلد';
  }

  // Check if we have length validation for this country code
  final expectedLength = countryPhoneLengths[countryCode];
  if (expectedLength != null && value.length != expectedLength) {
    // The code isolated left to right: in Arabic text "+966" shows as "966+".
    return 'رقم الهاتف لـ \u2066$countryCode\u2069 يجب أن يكون $expectedLength أرقام';
  }

  return null;
}
