namespace ComputerArchitectureAPI.Models
{
    public class Instruction
    {
        public int InstructionID { get; set; }
        public int ArchitectureID { get; set; }
        public string Mnemonics { get; set; }
        public string Opcode { get; set; }
        public bool Indirect { get; set; }
        public int NumberOfOperands { get; set; }
        public int DestinationOperand { get; set; }
        public string Action { get; set; }
        public int InstructionFormat { get; set; }
    }
}
