export type Student = { id:string; name:string; email:string; department:string; level:string; status:'Active'|'Pending'|'Inactive' };
export const initialStudents: Student[] = [
{id:'PU-2026-001',name:'Ama Serwaa Mensah',email:'ama.mensah@pentvars.edu.gh',department:'Computer Science',level:'Level 300',status:'Active'},
{id:'PU-2026-002',name:'Daniel Owusu',email:'daniel.owusu@pentvars.edu.gh',department:'Business Administration',level:'Level 200',status:'Active'},
{id:'PU-2026-003',name:'Abigail Arthur',email:'abigail.arthur@pentvars.edu.gh',department:'Nursing',level:'Level 100',status:'Pending'},
{id:'PU-2026-004',name:'Michael Boateng',email:'michael.boateng@pentvars.edu.gh',department:'Industrial Software Engineering',level:'Level 300',status:'Active'},
{id:'PU-2026-005',name:'Esi Nyarko',email:'esi.nyarko@pentvars.edu.gh',department:'Information Technology',level:'Level 400',status:'Inactive'},
{id:'PU-2026-006',name:'Samuel Agyeman',email:'samuel.agyeman@pentvars.edu.gh',department:'Computer Science',level:'Level 200',status:'Active'},
{id:'PU-2026-007',name:'Priscilla Addo',email:'priscilla.addo@pentvars.edu.gh',department:'Accounting',level:'Level 100',status:'Active'},
{id:'PU-2026-008',name:'Josephine Tetteh',email:'j.tetteh@pentvars.edu.gh',department:'Nursing',level:'Level 300',status:'Pending'}
];
export const courses = [
{code:'ISE 301',name:'Software Engineering',department:'Industrial Software Engineering',students:48,lecturer:'Dr. K. Mensah'},
{code:'ISE 305',name:'Database Management Systems',department:'Industrial Software Engineering',students:42,lecturer:'Mr. E. Asare'},
{code:'CSC 302',name:'Data Communications',department:'Computer Science',students:56,lecturer:'Dr. A. Ofori'},
{code:'BUS 201',name:'Business Communication',department:'Business Administration',students:64,lecturer:'Mrs. R. Antwi'},
{code:'NUR 210',name:'Foundations of Nursing',department:'Nursing',students:72,lecturer:'Ms. P. Badu'}
];
