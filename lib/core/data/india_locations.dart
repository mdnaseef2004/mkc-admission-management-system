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

/// Automatic PIN lookup with exact city matches + 3-digit regional fallback.
PinLookupResult? lookupIndianPin(String rawPin) {
  final pin = rawPin.trim();
  if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) return null;

  if (_kExactPinDirectory.containsKey(pin)) {
    return _kExactPinDirectory[pin];
  }

  final p3 = pin.substring(0, 3);
  if (p3 == '673') return const PinLookupResult(state: 'Kerala', district: 'Kozhikode', place: '');
  if (p3 == '676') return const PinLookupResult(state: 'Kerala', district: 'Malappuram', place: '');
  if (p3 == '682') return const PinLookupResult(state: 'Kerala', district: 'Ernakulam', place: '');
  if (p3 == '695') return const PinLookupResult(state: 'Kerala', district: 'Thiruvananthapuram', place: '');
  if (p3 == '670') return const PinLookupResult(state: 'Kerala', district: 'Kannur', place: '');
  if (p3 == '560') return const PinLookupResult(state: 'Karnataka', district: 'Bengaluru Urban', place: '');
  if (p3 == '600') return const PinLookupResult(state: 'Tamil Nadu', district: 'Chennai', place: '');
  if (p3 == '400') return const PinLookupResult(state: 'Maharashtra', district: 'Mumbai City', place: '');
  if (p3 == '110') return const PinLookupResult(state: 'Delhi', district: 'New Delhi', place: '');
  if (p3 == '500') return const PinLookupResult(state: 'Telangana', district: 'Hyderabad', place: '');

  return null;
}
