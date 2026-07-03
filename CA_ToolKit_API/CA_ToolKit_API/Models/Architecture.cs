using System;

namespace ComputerArchitectureAPI.Models
{
    public class Architecture
    {
        public int ArchitectureID { get; set; }
        public string Name { get; set; }
        public int MemorySize { get; set; }
        public int StackSize { get; set; }
        public int BusSize { get; set; }
        public int NumberOfRegisters { get; set; }
        public int NumberOfInstructions { get; set; }
        public DateTime CreatedOn { get; set; }
        public DateTime UpdatedOn { get; set; }
    }
}
