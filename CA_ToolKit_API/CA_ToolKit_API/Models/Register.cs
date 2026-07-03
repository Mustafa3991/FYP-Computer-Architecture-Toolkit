namespace ComputerArchitectureAPI.Models
{
    public class Register
    {
        public int RegisterID { get; set; }
        public string Name { get; set; }
        public int ArchitectureID { get; set; }
        public int RegisterSize { get; set; }
        public string Action { get; set; }

        // NEW: Distinguishes between General Purpose (false/0) and Flag (true/1)
        public bool FlagStatus { get; set; }

        // NEW: Unique binary or hex code (e.g., "000", "001") for instruction formats
        public string RegisterCode { get; set; }
    }
}