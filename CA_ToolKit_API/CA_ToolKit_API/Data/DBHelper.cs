using Microsoft.Data.SqlClient;

namespace ComputerArchitectureAPI.Data
{
    public static class DbHelper
    {
        public static string ConnectionString = @"Server=DESKTOP-OPDBA3U;Database=ComputerArchitecture;User Id=sa;Password=123;TrustServerCertificate=True;Encrypt=False;";
        public static SqlConnection GetConnection()
        {
            return new SqlConnection(ConnectionString);
        }
    }
}
