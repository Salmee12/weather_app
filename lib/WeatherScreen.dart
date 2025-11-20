import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

import 'Geolocator.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final searchController = TextEditingController(text: "Dhaka");
  bool isLoading = false;
  String? errorMessage;
  String? cityName;

  double? temp;
  double? wind;
  int? wCode;
  String? weatherDescription;

  double? high,low;
 List<Daily> dailyData = [];
  List<Hourly> hourly = [];

  Future<({String? city,double? lat, double? lon})> geoLocation(String city) async {
    try {
      final url = Uri.parse(
          "https://geocoding-api.open-meteo.com/v1/search?name=$city&count=1&format=json");
      final res = await http.get(url);
     // print("response: ${res.body}");

      if (res.statusCode != 200) {
        throw Exception("Geocoding failed ${res.statusCode}");
      }

      final deData = jsonDecode(res.body) as Map<String, dynamic>;
      final result = (deData['results'] as List?) ?? [];
      if (result.isEmpty) {
        throw Exception("City Not Found");
      }
      final m = result.first as Map<String, dynamic>;
      final lat = (m['latitude'] as num).toDouble();
      final lon = (m['longitude'] as num).toDouble();
      final name = "${m['name']}, ${m['country']}";
      print({"lat: $lat, lon: $lon, name: $name"});

      return (city: name, lat: lat, lon: lon);
    //  print("response: ${res.body}");
    }
    catch (e) {
      throw Exception(e.toString());
    }
  }
  Future<void> fetchUsers(String city) async {
    try {
      setState(() => isLoading = true);

       final geoData = await geoLocation(city);


      final url = Uri.parse(
          "https://api.open-meteo.com/v1/forecast?latitude=${geoData.lat}"
              "&longitude=${geoData.lon}1&daily=temperature_2m_max,temperature_2m_min,"
              "sunrise,sunset&hourly=temperature_2m,weather_code,wind_speed_10m&current=temperature_2m,"
              "weather_code,wind_speed_10m&timezone=auto"
      );


      final res = await http.get(url);

      if (res.statusCode != 200) {
        throw Exception("Weather fetch failed ${res.statusCode}");
      }

      final data = jsonDecode(res.body);

      var hourlyMap = data['hourly'] as Map<String, dynamic>;
      final hourlyTime = (hourlyMap['time'] as List).map((e) => DateTime.parse(e as String)).toList();
      final hourlyTemp = (hourlyMap['temperature_2m'] as List).map((e) => (e as num).toDouble()).toList();
      final hourlyCode = (hourlyMap['weather_code'] as List).map((e) => (e as num).toInt()).toList();
      final hourlyWind = (hourlyMap['wind_speed_10m'] as List).map((e) => (e as num).toDouble()).toList();
     // final hourlyData = <Hourly>[];
      for (int i = 0; i < hourlyTime.length; i++)
      { hourly.add( Hourly(
        time: hourlyTime[i],
        temp: hourlyTemp[i],
        weatherCode: hourlyCode[i],
      ),
      );}
      print(hourly[0].time );
      print(hourly[0].temp );
      print(hourly[0].weatherCode);

      var dailyMap = data['daily'] as Map<String, dynamic>;
      final dailyTime = (dailyMap['time'] as List).map((e) => DateTime.parse(e as String)).toList();
      final dailyTMin = (dailyMap['temperature_2m_min'] as List).map((e) => (e as num).toDouble()).toList();
      final dailyTMax = (dailyMap['temperature_2m_max'] as List).map((e) => (e as num).toDouble()).toList();
      // final dailyData = <Daily>[];
      for (int i = 0; i < dailyTime.length; i++)
      { dailyData.add( Daily(
        date: dailyTime[i],
        tMin: dailyTMin[i],
        tMax: dailyTMax[i],
      ),
      );}
      print("Daildata:\n ${dailyData[0].date}" );
      print(dailyData[0].tMin );
      print(dailyData[0].tMax );


      setState(() {
        cityName = geoData.city;
        temp = (data["current"]["temperature_2m"] as num).toDouble();
        wind = (data["current"]["wind_speed_10m"] as num).toDouble();
        wCode = (data["current"]["weather_code"] as num).toInt();
        weatherDescription = codeToDescription(wCode!);
      });
    } catch (e) {
      print("Error: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }


  String codeToDescription(int code){
    switch(code){
      case 0:
        return "Clear sky";
      case 1:case 2:case 3:
      return "Mainly clear, partly cloudy, and overcast";
      case 45:case 48:
      return "Fog and depositing rime fog";
      case 51:case 53:case 55:
       return "Drizzle: Light, moderate, and dense intensity";
      case 61:case 63:case 65:
      return "Rain: Slight, moderate and heavy intensity";

      case 80:case 81:case 82:
     return "Rain showers: Slight, moderate, and violent";
      case 96:case 99:
      return "Thunderstorm with slight and heavy hail";
      default:
        return "Unknown";
    }
  }

 Object codeToIcon(int code){
    switch(code){
      case 0:
        return Icon(Icons.sunny,color: Colors.orangeAccent);
      case 1:case 2:case 3:
        return Icon(Icons.sunny_snowing,color: Colors.orange[100]);
        //return "Mainly clear, partly cloudy, and overcast";
      case 45:case 48:
        return Icon(Icons.foggy,color: Colors.grey[400]);
       // return "Fog and depositing rime fog";
      case 51:case 53:case 55:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[400]);
       // return "Drizzle: Light, moderate, and dense intensity";
      case 61:case 63:case 65:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[400]);
        //return "Rain: Slight, moderate and heavy intensity";

      case 80:case 81:case 82:
      return Icon(Icons.cloudy_snowing,color: Colors.grey[800]);
       // return "Rain showers: Slight, moderate, and violent";
      case 96:case 99:
      return Icon(Icons.thunderstorm,color: Colors.yellowAccent);
       // return "Thunderstorm with slight and heavy hail";
      default:
        return "Unknown";
    }
  }

   Geolocator geolocator = Geolocator();
  @override
  @override
  void initState() {
    super.initState();
    _initLocation(); // call async function without await
  }

  Future<void> _initLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(accuracy: LocationAccuracy.high),
      );

      String? city = await getCityFromPosition(position);

      if (city != null) {
        fetchUsers(city);
      } else {
        print("Could not determine city from location");
      }
    } catch (e) {
      print("Error fetching location: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end:Alignment.bottomCenter,
            colors: [
              Colors.blue.shade200,
              Colors.blue.shade600,
              Colors.white,
            ],
          )
        ),
        child: ListView(
          children: [
              Row(
                children: [
                Expanded(child:
                TextField(
                  controller: searchController,
                  style: TextStyle(color: Colors.white),
                  onSubmitted: (value)=>fetchUsers(value),
            decoration: InputDecoration(
                labelText: "Enter city (e.g.. Dhaka)",
                labelStyle: TextStyle(color: Colors.white),
                enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide (color: Colors.white70)),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide (color: Colors.white),
          ) )
                )),
                  const SizedBox(width: 8,),
                  FilledButton(
                    onPressed: isLoading
                        ? null
                        : () async {await fetchUsers(searchController.text);
                      },

                    child: const Text("Search"),
                  )
        ],
              ),
            const SizedBox(height: 16,),
            if(isLoading)
              const LinearProgressIndicator(),
            if(errorMessage!= null)
              Text(errorMessage!, style: TextStyle(color: Colors.red),),
            Column(
              children: [Text("MY LOCATION", style: TextStyle(color:Colors.white,fontSize: 16, fontWeight: FontWeight.bold),),
                     if(cityName != null)
                       Text("$cityName", style: const TextStyle(color:Colors.white,fontSize: 20, fontWeight: FontWeight.bold),),
                     if(temp != null)
                       Text("${temp!.toStringAsFixed(1)} °C", style: const TextStyle(color:Colors.white,fontSize: 40, fontWeight: FontWeight.bold),),
                     if(wCode != null)
                       Row( mainAxisAlignment: MainAxisAlignment.center,
                         children: [
                           codeToIcon(wCode!) as Widget,
                           const SizedBox(width: 8,),
                           Text("$weatherDescription", style: const TextStyle(color:Colors.white,fontSize: 16, fontWeight: FontWeight.bold),)
                         ],
                       ),
                      if(wind != null)
                        Card(
                          color: Colors.white70,
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text("Wind Speed: ${wind!.toStringAsFixed(1)} km/h",
                              style: TextStyle(
                                  color: Colors.blueGrey,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold
                              ),),
                          ),
                        ),
                     if(hourly.isNotEmpty)
                       SingleChildScrollView(
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             const SizedBox(height: 16,),
                             const Text("Hourly Forecast:",
                               style: TextStyle(
                                   color: Colors.white,
                                   fontSize: 20,
                                   fontWeight: FontWeight.bold
                               ),),
                             const SizedBox(height: 8,),
                             SizedBox(
                               height: 150,
                               child: ListView.builder(
                                 scrollDirection: Axis.horizontal,
                                 itemCount: hourly.length,
                                 itemBuilder: (context, index){
                                   final hourData = hourly[index];
                                   return Card(
                                     color: Colors.white70,
                                     child: Container(
                                       width: 100,
                                       padding: EdgeInsets.all(8),
                                       child: Column(
                                         mainAxisAlignment: MainAxisAlignment.center,
                                         children: [
                                           Text("${hourData.time.hour}:00",
                                             style: TextStyle(
                                                 color: Colors.blueGrey,
                                                 fontSize: 16,
                                                 fontWeight: FontWeight.bold
                                             ),),
                                           const SizedBox(height: 8,),
                                           codeToIcon(hourData.weatherCode) as Widget,
                                           const SizedBox(height: 8,),
                                           Text("${hourData.temp.toStringAsFixed(1)} °C",
                                             style: TextStyle(
                                                 color: Colors.blueGrey,
                                                 fontSize: 16,
                                                 fontWeight: FontWeight.bold
                                             ),),
                                         ],
                                       ),
                                     ),
                                   );
                                 },
                               ),
                             ),
                              const SizedBox(height: 16,),
                              const Text("Daily Forecast:",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold
                                ),),
                              const SizedBox(height: 8,),
                              SizedBox(
                               height: 150,
                               child: ListView.builder(
                                 scrollDirection: Axis.horizontal,
                                 itemCount: dailyData.length,
                                 itemBuilder: (context, index){
                                   final dayData = dailyData[index];
                                   return Card(
                                     color: Colors.white70,
                                     child: Container(
                                       width: 120,
                                       padding: EdgeInsets.all(8),
                                       child: Column(
                                         mainAxisAlignment: MainAxisAlignment.center,
                                         children: [
                                           Text("${dayData.date.day}/${dayData.date.month}",
                                             style: TextStyle(
                                                 color: Colors.blueGrey,
                                                 fontSize: 16,
                                                 fontWeight: FontWeight.bold
                                             ),),
                                           const SizedBox(height: 8,),
                                           Text("Min: ${dayData.tMin.toStringAsFixed(1)} °C",
                                             style: TextStyle(
                                                 color: Colors.blueGrey,
                                                 fontSize: 16,
                                                 fontWeight: FontWeight.bold
                                             ),),
                                           const SizedBox(height: 4,),
                                           Text("Max: ${dayData.tMax.toStringAsFixed(1)} °C",
                                             style: TextStyle(
                                                 color: Colors.blueGrey,
                                                 fontSize: 16,
                                                 fontWeight: FontWeight.bold
                                             ),),
                                         ],
                                       ),
                                     ),
                                   );
                                 },
                               ),)
                           ],
                         ),
                       )

               ],

            )

          ],
        ),
      ),
    );
  }

}

class Hourly{
 final DateTime time;
 final double temp;
  final int weatherCode;

 Hourly({
    required this.time,
    required this.temp,
    required this.weatherCode,
  });
}

class Daily{
  final DateTime date;
  final double tMin, tMax;
  Daily({
    required this.date,
    required this.tMin,
    required this.tMax,
  });
}






