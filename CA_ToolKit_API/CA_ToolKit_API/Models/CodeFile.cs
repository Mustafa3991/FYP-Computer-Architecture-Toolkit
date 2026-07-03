using System;

namespace ComputerArchitectureAPI.Models
{
    public class CodeFile
    {
        public int FileID { get; set; }
        public string FileName { get; set; }
        public int ArchitectureID { get; set; }
        public DateTime SavedOn { get; set; }
        public string Code { get; set; }
    }
}
