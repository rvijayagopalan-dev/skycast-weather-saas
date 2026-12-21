import httpx
async def fetch_current(latitude: float, longitude: float):
    params={"latitude":latitude,"longitude":longitude,"current":"temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m","timezone":"auto"}
    async with httpx.AsyncClient(timeout=15) as client:
        response=await client.get("https://api.open-meteo.com/v1/forecast",params=params)
        response.raise_for_status()
        return response.json()
