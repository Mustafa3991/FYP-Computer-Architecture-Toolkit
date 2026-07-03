\# Computer Architecture Toolkit (FYP)



A Final Year Project (FYP) built to simulate and visualize core concepts of Computer Architecture.  

The system consists of a Flutter-based frontend and an ASP.NET Web API backend.



\---



\## Project Overview



The Computer Architecture Toolkit is an educational simulation tool designed to help students understand low-level CPU behavior.  

It focuses on instruction execution, cycle-by-cycle processing, and architectural components such as registers, memory, and instruction flow.



The system allows users to design instructions and observe how they execute internally using a structured simulation model.



\---



\## Project Structure



```

FYP-Computer-Architecture-Toolkit/

│

├── computer\_architecture\_toolkit/     # Flutter Frontend (UI)

├── CA\_ToolKit\_API/                    # Backend API (ASP.NET Web API)

└── README.md

```



\---



\## Tech Stack



\### Frontend

\- Flutter (Dart)

\- Material Design UI



\### Backend

\- ASP.NET Web API

\- C#



\### Tools

\- Visual Studio

\- Android Studio / VS Code

\- Git \& GitHub



\---



\## Features



\- Custom instruction design system (JSON-based operand structure)

\- Instruction execution simulation

\- CPU cycle visualization (fetch-decode-execute flow)

\- Register and memory abstraction layer

\- Flutter-based interactive UI

\- REST API communication between frontend and backend

\- Modular and extensible architecture design



\---



\## How to Run the Project



\### 1. Clone the Repository

```bash

git clone https://github.com/Mustafa3991/FYP-Computer-Architecture-Toolkit.git

cd FYP-Computer-Architecture-Toolkit

```



\### 2. Run Backend (ASP.NET API)

\- Open `CA\_ToolKit\_API` in Visual Studio

\- Restore NuGet packages

\- Run the project (IIS Express / Kestrel)

\- Note the local API URL (e.g., https://localhost:xxxx)



\### 3. Run Frontend (Flutter App)

```bash

cd computer\_architecture\_toolkit

flutter pub get

flutter run

```



Make sure the Flutter app is configured to point to the correct backend API URL.



\---



\## Notes



\- Ensure backend is running before starting the Flutter app

\- API endpoints handle instruction creation, execution, and simulation results

\- Project is designed for educational visualization of CPU architecture concepts



\---





