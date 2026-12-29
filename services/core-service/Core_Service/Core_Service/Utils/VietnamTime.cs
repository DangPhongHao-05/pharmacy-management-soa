namespace Core_Service.Utils
{
    public static class VietnamTime
    {
        private static readonly TimeZoneInfo Tz = ResolveTimeZone();

        private static TimeZoneInfo ResolveTimeZone()
        {
            try
            {
                return TimeZoneInfo.FindSystemTimeZoneById("Asia/Ho_Chi_Minh");
            }
            catch (TimeZoneNotFoundException)
            {
                try
                {
                    return TimeZoneInfo.FindSystemTimeZoneById("SE Asia Standard Time");
                }
                catch
                {
                    return TimeZoneInfo.CreateCustomTimeZone("ICT", TimeSpan.FromHours(7), "Vietnam Time", "Vietnam Time");
                }
            }
            catch
            {
                return TimeZoneInfo.CreateCustomTimeZone("ICT", TimeSpan.FromHours(7), "Vietnam Time", "Vietnam Time");
            }
        }

        public static DateTime Now() => TimeZoneInfo.ConvertTimeFromUtc(DateTime.UtcNow, Tz);

        public static DateOnly Today() => DateOnly.FromDateTime(Now());
    }
}
