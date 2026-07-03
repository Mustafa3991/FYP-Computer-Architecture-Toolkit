using System.Collections.Generic;

namespace ComputerArchitectureAPI.Models
{
    public class ArchitectureDetailsDTO
    {
        public Architecture Architecture { get; set; }
        public List<Register> Registers { get; set; }
        public List<Instruction> Instructions { get; set; }
        public List<AddressingModes> AddressingModes { get; set; }

    }
}
