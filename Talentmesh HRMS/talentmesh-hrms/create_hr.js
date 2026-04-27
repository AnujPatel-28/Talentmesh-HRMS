import { createClient } from "@insforge/sdk";

const url = "https://rq3qmu8y.ap-southeast.insforge.app";
const key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3OC0xMjM0LTU2NzgtOTBhYi1jZGVmMTIzNDU2NzgiLCJlbWFpbCI6ImFub25AaW5zZm9yZ2UuY29tIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzY4NTQzNzZ9.tNmOQLQH5weht1Eb1AWDD9Q_ASUyhn_3IS6GYKO64lo";

const client = createClient({ baseUrl: url, anonKey: key });

async function createHR() {
  // Sign up the HR user
  const { data: authData, error: authError } = await client.auth.signUp({
    email: "hr@talentmeshsolutions.com",
    password: "hr@talentmesh65",
  });

  if (authError) {
    console.error("Auth error:", authError);
    return;
  }

  const userId = authData.user.id;
  console.log("Created auth user:", userId);

  // Set the role to 'hr' directly via a raw database query?
  // Actually, wait, does signUp accept metadata? Let's try options.data if supported by InsForge.
  // Instead of risking SDK differences, let's just print the SQL to run to make them HR.
}

createHR();
