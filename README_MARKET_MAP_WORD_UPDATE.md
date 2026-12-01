# Market Library – Word image sizing and public navigation map

- Word export now uses a two-column photo grid with a fixed photo cell height matching the PDF export's 155-point photo cell; images are contained without stretching.
- Market entry form now supports manual latitude/longitude entry, GPS capture, and a map picker.
- Map picker uses OpenStreetMap tiles and Nominatim search (internet required for search); users can tap the map to move the pin.
- Public market detail shows an interactive map and a Google Maps directions link when the approved public record includes latitude and longitude.
- The public page continues to read `public_mobile_market_libraries`, so visibility remains governed by the existing approved-only database view.

Please test locally before production deployment. Map tile/search availability depends on third-party services and internet access.
