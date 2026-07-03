namespace ComputerArchitectureAPI.Models
{
    public class ExecutionState
    {
        public int StateID { get; set; }
        public int ArchitectureID { get; set; }
        public int InstructionID { get; set; }
        public string RegisterSnapshot { get; set; }
        public string StackSnapshot { get; set; }
        public string MemorySnapshot { get; set; }
        public string FlagRegisterSnapshot { get; set; }
        public string InstructionSnapshot { get; set; }
        public int StepNumber { get; set; }
    }
}
