using System;

namespace ComputerArchitectureAPI.Models
{
    public class AddressingModes
    {
        public int AddressingModeID { get; set; }

        public int ArchitectureID { get; set; }

        public string AddressingModeName { get; set; }
        public string AddressingModeCode { get; set; }
        public string AddressingModeSymbol { get; set; }

        public DateTime CreatedOn { get; set; }
        public DateTime UpdatedOn { get; set; }
    }
}
