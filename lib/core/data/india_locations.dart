/// Indian States & Union Territories -> Districts + PIN Lookup Helper.
const Map<String, List<String>> kIndiaStatesAndDistricts = {
  // 28 States
  'Andhra Pradesh': ['Anantapur', 'Chittoor', 'East Godavari', 'Guntur', 'Krishna', 'Kurnool', 'Nellore', 'Prakasam', 'Visakhapatnam', 'Vijayawada'],
  'Arunachal Pradesh': ['Itanagar', 'Papum Pare', 'Tawang', 'West Kameng', 'East Siang'],
  'Assam': ['Kamrup Metropolitan', 'Dibrugarh', 'Jorhat', 'Nagaon', 'Silchar', 'Tinsukia'],
  'Bihar': ['Patna', 'Gaya', 'Bhagalpur', 'Muzaffarpur', 'Darbhanga', 'Purnia'],
  'Chhattisgarh': ['Raipur', 'Bilaspur', 'Durg', 'Korba', 'Raigarh'],
  'Goa': ['North Goa', 'South Goa'],
  'Gujarat': ['Ahmedabad', 'Surat', 'Vadodara', 'Rajkot', 'Bhavnagar', 'Gandhinagar', 'Jamnagar'],
  'Haryana': ['Gurugram', 'Faridabad', 'Panipat', 'Ambala', 'Hisar', 'Karnal'],
  'Himachal Pradesh': ['Shimla', 'Kangra', 'Mandi', 'Solan', 'Kullu'],
  'Jharkhand': ['Ranchi', 'East Singhbhum', 'Dhanbad', 'Bokaro', 'Hazaribagh'],
  'Karnataka': ['Bengaluru Urban', 'Bengaluru Rural', 'Mysuru', 'Dakshina Kannada', 'Udupi', 'Belagavi', 'Hubballi-Dharwad', 'Kalaburagi', 'Shivamogga'],
  'Kerala': ['Kozhikode', 'Malappuram', 'Ernakulam', 'Thiruvananthapuram', 'Thrissur', 'Kannur', 'Kollam', 'Palakkad', 'Kottayam', 'Alappuzha', 'Wayanad', 'Kasaragod', 'Idukki', 'Pathanamthitta'],
  'Madhya Pradesh': ['Bhopal', 'Indore', 'Gwalior', 'Jabalpur', 'Ujjain', 'Sagar'],
  'Maharashtra': ['Mumbai City', 'Mumbai Suburban', 'Pune', 'Nagpur', 'Thane', 'Nashik', 'Aurangabad', 'Kolhapur'],
  'Manipur': ['Imphal West', 'Imphal East', 'Thoubal', 'Bishnupur'],
  'Meghalaya': ['East Khasi Hills', 'West Garo Hills', 'Ri Bhoi'],
  'Mizoram': ['Aizawl', 'Lunglei', 'Champhai'],
  'Nagaland': ['Kohima', 'Dimapur', 'Mokokchung'],
  'Odisha': ['Khordha', 'Cuttack', 'Sundargarh', 'Puri', 'Sambalpur'],
  'Punjab': ['Ludhiana', 'Amritsar', 'Jalandhar', 'Patiala', 'Mohali'],
  'Rajasthan': ['Jaipur', 'Jodhpur', 'Udaipur', 'Kota', 'Ajmer', 'Bikaner'],
  'Sikkim': ['Gangtok', 'Namchi', 'Gyalshing'],
  'Tamil Nadu': ['Chennai', 'Coimbatore', 'Madurai', 'Tiruchirappalli', 'Salem', 'Tirunelveli', 'Vellore', 'Erode'],
  'Telangana': ['Hyderabad', 'Rangareddy', 'Medchal-Malkajgiri', 'Warangal', 'Nizamabad', 'Karimnagar'],
  'Tripura': ['West Tripura', 'South Tripura', 'Dhalai'],
  'Uttar Pradesh': ['Lucknow', 'Noida / Gautam Buddha Nagar', 'Ghaziabad', 'Varanasi', 'Kanpur Nagar', 'Prayagraj', 'Agra', 'Aligarh'],
  'Uttarakhand': ['Dehradun', 'Haridwar', 'Nainital', 'Udham Singh Nagar'],
  'West Bengal': ['Kolkata', 'Howrah', 'North 24 Parganas', 'Darjeeling', 'Siliguri', 'Purba Bardhaman'],

  // 8 Union Territories
  'Andaman and Nicobar Islands': ['South Andaman', 'North and Middle Andaman', 'Nicobar'],
  'Chandigarh': ['Chandigarh'],
  'Dadra and Nagar Haveli and Daman and Diu': ['Dadra and Nagar Haveli', 'Daman', 'Diu'],
  'Delhi': ['New Delhi', 'Central Delhi', 'South Delhi', 'North Delhi', 'East Delhi', 'West Delhi'],
  'Jammu and Kashmir': ['Srinagar', 'Jammu', 'Anantnag', 'Baramulla'],
  'Ladakh': ['Leh', 'Kargil'],
  'Lakshadweep': ['Kavaratti', 'Agatti', 'Minicoy'],
  'Puducherry': ['Puducherry', 'Karaikal', 'Mahe', 'Yanam'],
};

class PinLookupResult {
  final String state;
  final String district;
  final String place;

  const PinLookupResult({
    required this.state,
    required this.district,
    required this.place,
  });
}

const Map<String, PinLookupResult> _kExactPinDirectory = {
  '673586': PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: 'Kaithapoyil'),
  '673571': PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: 'Kunnamangalam'),
  '673573': PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: 'Thamarassery'),
  '673001': PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: 'Kozhikode City'),
  '676505': PinLookupResult(state: 'Kerala', district: 'Malappuram', place: 'Malappuram Town'),
  '682001': PinLookupResult(state: 'Kerala', district: 'Ernakulam', place: 'Kochi'),
  '695001': PinLookupResult(state: 'Kerala', district: 'Thiruvananthapuram', place: 'Thiruvananthapuram'),
  '670001': PinLookupResult(state: 'Kerala', district: 'Kannur', place: 'Kannur'),
  '560001': PinLookupResult(state: 'Karnataka', district: 'Bengaluru Urban', place: 'Bengaluru'),
  '575001': PinLookupResult(state: 'Karnataka', district: 'Dakshina Kannada', place: 'Mangaluru'),
  '600001': PinLookupResult(state: 'Tamil Nadu', district: 'Chennai', place: 'Chennai'),
  '641001': PinLookupResult(state: 'Tamil Nadu', district: 'Coimbatore', place: 'Coimbatore'),
  '400001': PinLookupResult(state: 'Maharashtra', district: 'Mumbai City', place: 'Mumbai'),
  '411001': PinLookupResult(state: 'Maharashtra', district: 'Pune', place: 'Pune'),
  '110001': PinLookupResult(state: 'Delhi', district: 'New Delhi', place: 'Connaught Place'),
  '500001': PinLookupResult(state: 'Telangana', district: 'Hyderabad', place: 'Hyderabad'),
  '226001': PinLookupResult(state: 'Uttar Pradesh', district: 'Lucknow', place: 'Lucknow'),
  '700001': PinLookupResult(state: 'West Bengal', district: 'Kolkata', place: 'Kolkata'),
};

const Map<String, PinLookupResult> _k3DigitPinDirectory = {
  // Kerala (670-696)
  '670': PinLookupResult(state: 'Kerala', district: 'Kannur', place: ''),
  '671': PinLookupResult(state: 'Kerala', district: 'Kasaragod', place: ''),
  '673': PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: ''),
  '676': PinLookupResult(state: 'Kerala', district: 'Malappuram', place: ''),
  '678': PinLookupResult(state: 'Kerala', district: 'Palakkad', place: ''),
  '679': PinLookupResult(state: 'Kerala', district: 'Palakkad', place: ''),
  '680': PinLookupResult(state: 'Kerala', district: 'Thrissur', place: ''),
  '681': PinLookupResult(state: 'Kerala', district: 'Kottayam', place: ''),
  '682': PinLookupResult(state: 'Kerala', district: 'Ernakulam', place: ''),
  '683': PinLookupResult(state: 'Kerala', district: 'Ernakulam', place: ''),
  '685': PinLookupResult(state: 'Kerala', district: 'Idukki', place: ''),
  '686': PinLookupResult(state: 'Kerala', district: 'Kottayam', place: ''),
  '688': PinLookupResult(state: 'Kerala', district: 'Alappuzha', place: ''),
  '689': PinLookupResult(state: 'Kerala', district: 'Pathanamthitta', place: ''),
  '690': PinLookupResult(state: 'Kerala', district: 'Alappuzha', place: ''),
  '691': PinLookupResult(state: 'Kerala', district: 'Kollam', place: ''),
  '695': PinLookupResult(state: 'Kerala', district: 'Thiruvananthapuram', place: ''),
  '696': PinLookupResult(state: 'Kerala', district: 'Thiruvananthapuram', place: ''),

  // Karnataka (560-591)
  '560': PinLookupResult(state: 'Karnataka', district: 'Bengaluru Urban', place: ''),
  '561': PinLookupResult(state: 'Karnataka', district: 'Bengaluru Rural', place: ''),
  '562': PinLookupResult(state: 'Karnataka', district: 'Bengaluru Rural', place: ''),
  '563': PinLookupResult(state: 'Karnataka', district: 'Kolar', place: ''),
  '570': PinLookupResult(state: 'Karnataka', district: 'Mysuru', place: ''),
  '571': PinLookupResult(state: 'Karnataka', district: 'Mysuru', place: ''),
  '572': PinLookupResult(state: 'Karnataka', district: 'Tumakuru', place: ''),
  '573': PinLookupResult(state: 'Karnataka', district: 'Hassan', place: ''),
  '574': PinLookupResult(state: 'Karnataka', district: 'Dakshina Kannada', place: ''),
  '575': PinLookupResult(state: 'Karnataka', district: 'Dakshina Kannada', place: ''),
  '577': PinLookupResult(state: 'Karnataka', district: 'Shivamogga', place: ''),
  '580': PinLookupResult(state: 'Karnataka', district: 'Dharwad', place: ''),
  '581': PinLookupResult(state: 'Karnataka', district: 'Uttara Kannada', place: ''),
  '582': PinLookupResult(state: 'Karnataka', district: 'Gadag', place: ''),
  '583': PinLookupResult(state: 'Karnataka', district: 'Ballari', place: ''),
  '584': PinLookupResult(state: 'Karnataka', district: 'Raichur', place: ''),
  '585': PinLookupResult(state: 'Karnataka', district: 'Kalaburagi', place: ''),
  '586': PinLookupResult(state: 'Karnataka', district: 'Vijayapura', place: ''),
  '587': PinLookupResult(state: 'Karnataka', district: 'Bagalkot', place: ''),
  '590': PinLookupResult(state: 'Karnataka', district: 'Belagavi', place: ''),
  '591': PinLookupResult(state: 'Karnataka', district: 'Belagavi', place: ''),

  // Tamil Nadu & Puducherry (600-643)
  '600': PinLookupResult(state: 'Tamil Nadu', district: 'Chennai', place: ''),
  '601': PinLookupResult(state: 'Tamil Nadu', district: 'Thiruvallur', place: ''),
  '602': PinLookupResult(state: 'Tamil Nadu', district: 'Kanchipuram', place: ''),
  '603': PinLookupResult(state: 'Tamil Nadu', district: 'Chengalpattu', place: ''),
  '604': PinLookupResult(state: 'Tamil Nadu', district: 'Villupuram', place: ''),
  '605': PinLookupResult(state: 'Puducherry', district: 'Puducherry', place: ''),
  '606': PinLookupResult(state: 'Tamil Nadu', district: 'Tiruvannamalai', place: ''),
  '607': PinLookupResult(state: 'Tamil Nadu', district: 'Cuddalore', place: ''),
  '608': PinLookupResult(state: 'Tamil Nadu', district: 'Cuddalore', place: ''),
  '609': PinLookupResult(state: 'Tamil Nadu', district: 'Nagapattinam', place: ''),
  '610': PinLookupResult(state: 'Tamil Nadu', district: 'Tiruvarur', place: ''),
  '611': PinLookupResult(state: 'Tamil Nadu', district: 'Nagapattinam', place: ''),
  '612': PinLookupResult(state: 'Tamil Nadu', district: 'Thanjavur', place: ''),
  '613': PinLookupResult(state: 'Tamil Nadu', district: 'Thanjavur', place: ''),
  '614': PinLookupResult(state: 'Tamil Nadu', district: 'Thanjavur', place: ''),
  '620': PinLookupResult(state: 'Tamil Nadu', district: 'Tiruchirappalli', place: ''),
  '621': PinLookupResult(state: 'Tamil Nadu', district: 'Tiruchirappalli', place: ''),
  '622': PinLookupResult(state: 'Tamil Nadu', district: 'Pudukkottai', place: ''),
  '623': PinLookupResult(state: 'Tamil Nadu', district: 'Ramanathapuram', place: ''),
  '624': PinLookupResult(state: 'Tamil Nadu', district: 'Dindigul', place: ''),
  '625': PinLookupResult(state: 'Tamil Nadu', district: 'Madurai', place: ''),
  '626': PinLookupResult(state: 'Tamil Nadu', district: 'Virudhunagar', place: ''),
  '627': PinLookupResult(state: 'Tamil Nadu', district: 'Tirunelveli', place: ''),
  '628': PinLookupResult(state: 'Tamil Nadu', district: 'Thoothukudi', place: ''),
  '629': PinLookupResult(state: 'Tamil Nadu', district: 'Kanniyakumari', place: ''),
  '630': PinLookupResult(state: 'Tamil Nadu', district: 'Sivaganga', place: ''),
  '631': PinLookupResult(state: 'Tamil Nadu', district: 'Vellore', place: ''),
  '632': PinLookupResult(state: 'Tamil Nadu', district: 'Vellore', place: ''),
  '635': PinLookupResult(state: 'Tamil Nadu', district: 'Krishnagiri', place: ''),
  '636': PinLookupResult(state: 'Tamil Nadu', district: 'Salem', place: ''),
  '637': PinLookupResult(state: 'Tamil Nadu', district: 'Namakkal', place: ''),
  '638': PinLookupResult(state: 'Tamil Nadu', district: 'Erode', place: ''),
  '639': PinLookupResult(state: 'Tamil Nadu', district: 'Karur', place: ''),
  '641': PinLookupResult(state: 'Tamil Nadu', district: 'Coimbatore', place: ''),
  '642': PinLookupResult(state: 'Tamil Nadu', district: 'Tiruppur', place: ''),
  '643': PinLookupResult(state: 'Tamil Nadu', district: 'The Nilgiris', place: ''),

  // Major Cities / UTs across India
  '110': PinLookupResult(state: 'Delhi', district: 'New Delhi', place: ''),
  '160': PinLookupResult(state: 'Chandigarh', district: 'Chandigarh', place: ''),
  '226': PinLookupResult(state: 'Uttar Pradesh', district: 'Lucknow', place: ''),
  '400': PinLookupResult(state: 'Maharashtra', district: 'Mumbai City', place: ''),
  '403': PinLookupResult(state: 'Goa', district: 'North Goa', place: ''),
  '411': PinLookupResult(state: 'Maharashtra', district: 'Pune', place: ''),
  '440': PinLookupResult(state: 'Maharashtra', district: 'Nagpur', place: ''),
  '500': PinLookupResult(state: 'Telangana', district: 'Hyderabad', place: ''),
  '520': PinLookupResult(state: 'Andhra Pradesh', district: 'Krishna', place: ''),
  '530': PinLookupResult(state: 'Andhra Pradesh', district: 'Visakhapatnam', place: ''),
  '700': PinLookupResult(state: 'West Bengal', district: 'Kolkata', place: ''),
};

const Map<String, String> _k2DigitStateDirectory = {
  '11': 'Delhi',
  '12': 'Haryana',
  '13': 'Haryana',
  '14': 'Punjab',
  '15': 'Punjab',
  '16': 'Punjab',
  '17': 'Himachal Pradesh',
  '18': 'Jammu and Kashmir',
  '19': 'Jammu and Kashmir',
  '20': 'Uttar Pradesh',
  '21': 'Uttar Pradesh',
  '22': 'Uttar Pradesh',
  '23': 'Uttar Pradesh',
  '24': 'Uttar Pradesh',
  '25': 'Uttar Pradesh',
  '26': 'Uttar Pradesh',
  '27': 'Uttar Pradesh',
  '28': 'Uttar Pradesh',
  '30': 'Rajasthan',
  '31': 'Rajasthan',
  '32': 'Rajasthan',
  '33': 'Rajasthan',
  '34': 'Rajasthan',
  '36': 'Gujarat',
  '37': 'Gujarat',
  '38': 'Gujarat',
  '39': 'Gujarat',
  '40': 'Maharashtra',
  '41': 'Maharashtra',
  '42': 'Maharashtra',
  '43': 'Maharashtra',
  '44': 'Maharashtra',
  '45': 'Madhya Pradesh',
  '46': 'Madhya Pradesh',
  '47': 'Madhya Pradesh',
  '48': 'Madhya Pradesh',
  '49': 'Chhattisgarh',
  '50': 'Telangana',
  '51': 'Andhra Pradesh',
  '52': 'Andhra Pradesh',
  '53': 'Andhra Pradesh',
  '56': 'Karnataka',
  '57': 'Karnataka',
  '58': 'Karnataka',
  '59': 'Karnataka',
  '60': 'Tamil Nadu',
  '61': 'Tamil Nadu',
  '62': 'Tamil Nadu',
  '63': 'Tamil Nadu',
  '64': 'Tamil Nadu',
  '67': 'Kerala',
  '68': 'Kerala',
  '69': 'Kerala',
  '70': 'West Bengal',
  '71': 'West Bengal',
  '72': 'West Bengal',
  '73': 'West Bengal',
  '74': 'West Bengal',
  '75': 'Odisha',
  '76': 'Odisha',
  '77': 'Odisha',
  '78': 'Assam',
  '80': 'Bihar',
  '81': 'Bihar',
  '82': 'Bihar',
  '83': 'Jharkhand',
  '84': 'Bihar',
  '85': 'Bihar',
};

/// Automatic PIN lookup with exact city matches + 3-digit district & 2-digit state fallback.
PinLookupResult? lookupIndianPin(String rawPin) {
  final pin = rawPin.trim();
  if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) return null;

  if (_kExactPinDirectory.containsKey(pin)) {
    return _kExactPinDirectory[pin];
  }

  final p3 = pin.substring(0, 3);
  if (_k3DigitPinDirectory.containsKey(p3)) {
    return _k3DigitPinDirectory[p3];
  }

  final p2 = pin.substring(0, 2);
  final stateMatch = _k2DigitStateDirectory[p2];
  if (stateMatch != null) {
    return PinLookupResult(state: stateMatch, district: '', place: '');
  }

  return null;
}
