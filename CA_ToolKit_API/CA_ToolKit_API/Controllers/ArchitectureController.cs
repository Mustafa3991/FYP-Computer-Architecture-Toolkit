using ComputerArchitectureAPI.Data.Services;
using ComputerArchitectureAPI.Models;
using ComputerArchitectureToolkitAPI.Models;
using System;
using System.Collections.Generic;
using System.Net;
using System.Web.Http;
//using System.Web.Mvc;

namespace ComputerArchitectureAPI.Controllers
{

    [RoutePrefix("api/architecture")]
    public class ArchitectureController : ApiController
    {
        private readonly ArchitectureService _service = new ArchitectureService();

        // Define the binding DTO model at the top or bottom of your controller file
        public class FavoriteToggleModel
        {
            public int UserId { get; set; }
            public int ArchitectureId { get; set; }
            public bool IsFavourite { get; set; }
        }

        //-------------------------------- Architecture --------------------------------

        [HttpPost]
        [Route("add")]
        public IHttpActionResult AddArchitecture([FromBody] Architecture model)
        {
            if (_service.AddArchitecture(model))
                return Ok(new { message = "Architecture added successfully" });

            return Content(HttpStatusCode.BadRequest, new { message = "Failed to add architecture" });
        }

        [HttpGet]
        [Route("all")]
        public IHttpActionResult GetAllArchitectures()
        {
            var list = _service.GetAllArchitectures();
            return Ok(list);
        }

        [HttpGet]
        [Route("{id:int}")]
        public IHttpActionResult GetArchitectureById(int id)
        {
            var arch = _service.GetArchitectureById(id);
            if (arch != null)
                return Ok(arch);

            return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });
        }

        [HttpGet]
        [Route("{id:int}/details")]
        public IHttpActionResult GetArchitectureDetails(int id)
        {
            try
            {
                var architecture = _service.GetArchitectureById(id);
                if (architecture == null)
                    return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

                // We will execute these one by one to see which one fails
                var registers = _service.GetRegistersByArchitectureId(id);
                var instructions = _service.GetInstructionsByArchitectureId(id);
                var addressingModes = _service.GetAddressingModesByArchitectureId(id);

                return Ok(new ArchitectureDetailsDTO
                {
                    Architecture = architecture,
                    Registers = registers,
                    Instructions = instructions,
                    AddressingModes = addressingModes
                });
            }
            catch (Exception ex)
            {
                // THIS WILL FORCE THE ERROR TO SHOW IN FLUTTER
                return Content(HttpStatusCode.InternalServerError, new
                {
                    error = ex.Message,
                    stack = ex.StackTrace,
                    source = ex.Source
                });
            }
        }

        //-------------------------------- Registers --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/register/add")]
        public IHttpActionResult AddRegister(int architectureId, [FromBody] Register model)
        {
            var architecture = _service.GetArchitectureById(architectureId);
            if (architecture == null)
                return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

            model.ArchitectureID = architectureId;
            model.RegisterSize = architecture.BusSize;

            var result = _service.AddRegister(model);

            if (result.success)
                return Ok(new { message = result.message });

            return Content(HttpStatusCode.BadRequest, new { message = result.message });
        }

        [HttpPost]
        [Route("{architectureId:int}/register/addList")]
        public IHttpActionResult AddRegistersList(int architectureId, [FromBody] List<Register> list)
        {
            var architecture = _service.GetArchitectureById(architectureId);
            if (architecture == null)
                return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

            foreach (var reg in list)
            {
                reg.ArchitectureID = architectureId;
                reg.RegisterSize = architecture.BusSize;
            }

            var result = _service.AddRegisters(list);

            if (result.success)
                return Ok(new { message = "All registers added successfully.", details = result.messages });

            return Content(HttpStatusCode.BadRequest, new { message = "Some registers failed to add.", details = result.messages });
        }

        [HttpGet]
        [Route("{architectureId:int}/register/all")]
        public IHttpActionResult GetRegisters(int architectureId)
        {
            var list = _service.GetRegistersByArchitectureId(architectureId);
            return Ok(list);
        }

        //-------------------------------- Instructions --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/instruction/add")]
        public IHttpActionResult AddInstruction(int architectureId, [FromBody] Instruction model)
        {
            model.ArchitectureID = architectureId;

            var result = _service.AddInstruction(model);

            if (result.success)
                return Ok(new { message = result.message });

            return Content(HttpStatusCode.BadRequest, new { message = result.message });
        }

        [HttpPost]
        [Route("{architectureId:int}/instruction/addList")]
        public IHttpActionResult AddInstructionsList(int architectureId, [FromBody] List<Instruction> list)
        {
            foreach (var ins in list)
            {
                ins.ArchitectureID = architectureId;
            }

            var result = _service.AddInstructions(list);

            if (result.success)
                return Ok(new { message = "All instructions added successfully.", details = result.messages });

            return Content(HttpStatusCode.BadRequest, new { message = "Some instructions failed to add.", details = result.messages });
        }


        [HttpGet]
        [Route("{architectureId:int}/instruction/all")]
        public IHttpActionResult GetInstructions(int architectureId)
        {
            var list = _service.GetInstructionsByArchitectureId(architectureId);
            return Ok(list);
        }

        //-------------------------------- Addressing Modes --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/addressingmode/add")]
        public IHttpActionResult AddAddressingMode(int architectureId, [FromBody] AddressingModes model)
        {
            try
            {
                // Verify architecture exists
                var architecture = _service.GetArchitectureById(architectureId);
                if (architecture == null)
                    return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

                model.ArchitectureID = architectureId;
                var result = _service.AddAddressingMode(model);

                if (result.success)
                    return Ok(new
                    {
                        message = result.message,
                        data = model
                    });

                return Content(HttpStatusCode.BadRequest, new { message = result.message });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        // CREATE: POST api/architecture/{architectureId}/addressingmode/addlist
        [HttpPost]
        [Route("{architectureId:int}/addressingmode/addlist")]
        public IHttpActionResult AddAddressingModesList(int architectureId, [FromBody] List<AddressingModes> list)
        {
            try
            {
                // Verify architecture exists
                var architecture = _service.GetArchitectureById(architectureId);
                if (architecture == null)
                    return Content(HttpStatusCode.NotFound, new { message = "Architecture not found" });

                // Set architecture ID for all modes
                foreach (var mode in list)
                {
                    mode.ArchitectureID = architectureId;
                }

                var result = _service.AddAddressingModes(list);

                if (result.success)
                    return Ok(new
                    {
                        message = "All addressing modes added successfully.",
                        details = result.messages
                    });

                return Content(HttpStatusCode.BadRequest, new
                {
                    message = "Some addressing modes failed to add.",
                    details = result.messages
                });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        // READ: GET api/architecture/{architectureId}/addressingmode/all
        [HttpGet]
        [Route("{architectureId:int}/addressingmode/all")]
        public IHttpActionResult GetAddressingModes(int architectureId)
        {
            try
            {
                var list = _service.GetAddressingModesByArchitectureId(architectureId);
                return Ok(list);
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        // READ: GET api/architecture/addressingmode/{id}
        [HttpGet]
        [Route("{architectureId:int}/addressingmode/{id:int}")]
        public IHttpActionResult GetAddressingModeById(int id)
        {
            try
            {
                var mode = _service.GetAddressingModeById(id);
                if (mode == null)
                    return Content(HttpStatusCode.NotFound, new { message = "Addressing mode not found" });

                return Ok(mode);
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        // UPDATE: PUT api/architecture/addressingmode/update/{id}
        [HttpPut]
        [Route("{architectureId:int}/addressingmode/update/{id:int}")]
        public IHttpActionResult UpdateAddressingMode(int id, [FromBody] AddressingModes model)
        {
            try
            {
                // Verify addressing mode exists
                var existingMode = _service.GetAddressingModeById(id);
                if (existingMode == null)
                    return Content(HttpStatusCode.NotFound, new { message = "Addressing mode not found" });

                model.AddressingModeID = id;
                model.ArchitectureID = existingMode.ArchitectureID; // Preserve original architecture ID

                var result = _service.UpdateAddressingMode(model);

                if (result.success)
                    return Ok(new
                    {
                        message = result.message,
                        data = model
                    });

                return Content(HttpStatusCode.BadRequest, new { message = result.message });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        // DELETE: DELETE api/architecture/addressingmode/delete/{id}
        [HttpDelete]
        [Route("{architectureId:int}/addressingmode/delete/{id:int}")]
        public IHttpActionResult DeleteAddressingMode(int id)
        {
            try
            {
                var result = _service.DeleteAddressingMode(id);

                if (result.success)
                    return Ok(new { message = result.message });

                return Content(HttpStatusCode.NotFound, new { message = result.message });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }


        //-------------------------------- Code Files --------------------------------

        [HttpPost]
        [Route("{architectureId:int}/codefile/add")]
        public IHttpActionResult SaveCodeFile(int architectureId, [FromBody] CodeFile model)
        {
            model.ArchitectureID = architectureId;

            if (_service.SaveCodeFile(model))
                return Ok(new { message = "Code file saved successfully" });

            return Content(HttpStatusCode.BadRequest, new { message = "Failed to save code file" });
        }

        [HttpGet]
        [Route("{architectureId:int}/codefile/all")]
        public IHttpActionResult GetCodeFiles(int architectureId)
        {
            var list = _service.GetCodeFiles(architectureId);
            return Ok(list);
        }

        [HttpGet]
        [Route("codefile/{fileId:int}")]
        public IHttpActionResult GetCodeFileById(int fileId)
        {
            var file = _service.GetCodeFileById(fileId);
            if (file != null)
                return Ok(file);

            return Content(HttpStatusCode.NotFound, new { message = "Code file not found" });
        }

        //-----------------------------------------------Full Architecture Creation---------------------------------

        [HttpPost]
        [Route("create-full")]
        public IHttpActionResult CreateFullArchitecture([FromBody] ArchitectureDetailsDTO model)
        {
            if (model == null || model.Architecture == null)
            {
                return BadRequest("Invalid data provided.");
            }

            try
            {
                // 1. Save the main Architecture first to get its ID
                if (!_service.AddArchitecture(model.Architecture))
                {
                    return Content(HttpStatusCode.BadRequest, new { message = "Failed to create Architecture base." });
                }

                // Get the ID of the architecture we just created
                // (Assuming your service updates the model object with the new Identity ID)
                int newId = model.Architecture.ArchitectureID;

                // 2. Save Registers
                if (model.Registers != null && model.Registers.Count > 0)
                {
                    foreach (var reg in model.Registers) { reg.ArchitectureID = newId; }
                    _service.AddRegisters(model.Registers);
                }

                // 3. Save Instructions
                if (model.Instructions != null && model.Instructions.Count > 0)
                {
                    foreach (var ins in model.Instructions) { ins.ArchitectureID = newId; }
                    _service.AddInstructions(model.Instructions);
                }

                // 4. Save Addressing Modes
                if (model.AddressingModes != null && model.AddressingModes.Count > 0)
                {
                    foreach (var mode in model.AddressingModes) { mode.ArchitectureID = newId; }
                    _service.AddAddressingModes(model.AddressingModes);
                }

                return Ok(new { message = "Full Architecture created successfully!", architectureId = newId });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }


        //-----------------------------------------------Full Architecture Update--------------------------------------

        [HttpPut]
        [Route("update-full/{id:int}")]
        public IHttpActionResult UpdateFullArchitecture(int id, [FromBody] ArchitectureDetailsDTO model)
        {
            if (model == null || model.Architecture == null) return BadRequest("Invalid data.");

            // Inside UpdateFullArchitecture
            var existing = _service.GetArchitectureById(id);
            if (existing == null)
            {
                return Content(HttpStatusCode.NotFound, new { message = $"Architecture with ID {id} does not exist." });
            }

            try
            {
                // 1. Update the base architecture (Name, MemorySize, etc.)
                // You'll need a service method like _service.UpdateArchitecture(id, model.Architecture)
                _service.UpdateArchitecture(id, model.Architecture);

                // 2. Clear out the old sub-data (The Clean Slate)
                _service.DeleteAllSubDataByArchitectureId(id);

                // 3. Re-insert the new lists (reuse your existing logic)
                if (model.Registers != null)
                {
                    foreach (var reg in model.Registers) { reg.ArchitectureID = id; }
                    _service.AddRegisters(model.Registers);
                }

                if (model.Instructions != null)
                {
                    foreach (var ins in model.Instructions) { ins.ArchitectureID = id; }
                    _service.AddInstructions(model.Instructions);
                }

                if (model.AddressingModes != null)
                {
                    foreach (var mode in model.AddressingModes) { mode.ArchitectureID = id; }
                    _service.AddAddressingModes(model.AddressingModes);
                }

                return Ok(new { message = "Architecture updated successfully!" });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }


        //-----------------------------------------------User Model-----------------------------------------
        public class ForgotPasswordRequest
        {
            public string Email { get; set; }
            public string Password { get; set; }
        }

        [HttpPut]
        [Route("forgot-password")]
        public IHttpActionResult ForgotPassword([FromBody] ForgotPasswordRequest model)
        {
            if (model == null)
                return BadRequest("Invalid data.");

            if (string.IsNullOrWhiteSpace(model.Email))
                return BadRequest("Email is required.");

            if (string.IsNullOrWhiteSpace(model.Password))
                return BadRequest("Password is required.");

            var result = _service.ForgotPassword(model.Email, model.Password);

            if (result.success)
                return Ok(new { message = result.message });

            return Content(HttpStatusCode.BadRequest, new { message = result.message });
        }

        [HttpPost]
        [Route("register")]
        public IHttpActionResult Register([FromBody] User model)
        {
            try
            {
                if (model == null)
                    return BadRequest("Invalid data.");

                if (string.IsNullOrWhiteSpace(model.Email))
                    return BadRequest("Email is required.");

                if (string.IsNullOrWhiteSpace(model.Password))
                    return BadRequest("Password is required.");

                var result = _service.Register(model);

                if (result.success)
                    return Ok(new { message = result.message });

                return Content(HttpStatusCode.BadRequest, new { message = result.message });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }



        [HttpPost]
        [Route("login")]
        public IHttpActionResult Login([FromBody] User model)
        {
            try
            {
                if (model == null)
                    return BadRequest("Invalid data.");

                if (string.IsNullOrWhiteSpace(model.Email))
                    return BadRequest("Email is required.");

                if (string.IsNullOrWhiteSpace(model.Password))
                    return BadRequest("Password is required.");

                var user = _service.Login(model.Email, model.Password);

                if (user == null)
                {
                    return Content(
                        HttpStatusCode.Unauthorized,
                        new { message = "Invalid email or password." }
                    );
                }

                return Ok(new
                {
                    message = "Login successful",
                    user = new
                    {
                        user.UserID,
                        user.Email,
                        user.Role
                    }
                });
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        [HttpGet]
        [Route("users")]
        public IHttpActionResult GetUsers()
        {
            try
            {
                var users = _service.GetAllUsers();
                return Ok(users);
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        [HttpPut]
        [Route("make-admin/{id:int}")]
        public IHttpActionResult MakeAdmin(int id)
        {
            try
            {
                var result = _service.MakeAdmin(id);

                if (result)
                    return Ok(new { message = "User role updated to Admin." });

                return Content(
                    HttpStatusCode.BadRequest,
                    new { message = "Failed to update user role." }
                );
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }
        [HttpPut]
        [Route("make-user/{id:int}")]
        public IHttpActionResult MakeUser(int id)
        {
            try
            {
                var result = _service.MakeUser(id);

                if (result)
                    return Ok(new { message = "Admin role updated to User." });

                return Content(
                    HttpStatusCode.BadRequest,
                    new { message = "Failed to update user role." }
                );
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        [HttpDelete]
        [Route("delete-user/{id:int}")]
        public IHttpActionResult DeleteUser(int id)
        {
            try
            {
                var result = _service.DeleteUser(id);

                if (result)
                    return Ok(new { message = "User deleted successfully." });

                return Content(
                    HttpStatusCode.BadRequest,
                    new { message = "Failed to delete user." }
                );
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }

        //--------------------------------------------------Delete Architecture------------------------------------
        [HttpDelete]
        [Route("{architectureId:int}/delete")]
        public IHttpActionResult DeleteArchitecture(int architectureId) // <-- Changed to IHttpActionResult
        {
            try
            {
                var service = new ArchitectureService();
                bool isDeleted = service.DeleteArchitectureCascade(architectureId);

                if (!isDeleted)
                {
                    return NotFound(); // <-- .NET Framework native NotFound() helper
                }

                return Ok(new { message = "Architecture and all associated modules deleted successfully." });
            }
            catch (Exception ex)
            {
                // <-- Replaced ASP.NET Core StatusCode(500) with Web API native InternalServerError
                return InternalServerError(ex);
            }
        }


        //---------------------------------------------------Favorite Architectures--------------------------------------
        [HttpGet]
        [Route("user/{userId:int}/favorites")]
        public IHttpActionResult GetUserFavorites(int userId)
        {
            try
            {
                var service = new ArchitectureService();
                List<int> favoriteIds = service.GetUserFavoriteIds(userId);
                return Ok(favoriteIds); // Returns a clean JSON array: [12, 32, 45]
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }


        // -----------------------------------------------------------------------------

        [HttpPut]
        [Route("toggle-favorite")]
        public IHttpActionResult ToggleFavorite([FromBody] FavoriteToggleModel model)
        {
            if (model == null)
            {
                return BadRequest("Payload data cannot be null.");
            }

            try
            {
                var service = new ArchitectureService();

                // Pass the extracted properties directly into your working service logic method
                bool success = service.ToggleFavorite(model.UserId, model.ArchitectureId, model.IsFavourite);

                if (success)
                {
                    return Ok(new { message = "Favorite status successfully processed." });
                }
                else
                {
                    return BadRequest("Database processing error. No modifications were recorded.");
                }
            }
            catch (Exception ex)
            {
                return InternalServerError(ex);
            }
        }
    }
}