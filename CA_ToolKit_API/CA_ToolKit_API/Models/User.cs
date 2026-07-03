using System;

namespace ComputerArchitectureToolkitAPI.Models
{
    public class User
    {
        public int UserID { get; set; }

        public string Email { get; set; }

        public string Password { get; set; }

        public string Role { get; set; }

        public DateTime CreatedOn { get; set; }
    }
}