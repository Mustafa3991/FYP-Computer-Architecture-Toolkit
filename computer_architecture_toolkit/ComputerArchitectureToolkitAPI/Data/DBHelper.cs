using Microsoft.Data.SqlClient;

namespace ComputerArchitectureAPI.Data
{
    public static class DbHelper
    {
        public static string ConnectionString = @"Server=DESKTOP-HTROSOV;Database=ComputerArchitecture;User Id=sa;Password=123;TrustServerCertificate=True;";

        public static SqlConnection GetConnection()
        {
            return new SqlConnection(ConnectionString);
        }
    }
}
