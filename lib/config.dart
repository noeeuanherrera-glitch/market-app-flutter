// Constantes de configuración de la app.

// Backend Spring Boot. En el celular se usa "localhost" gracias a:
//   adb reverse tcp:8091 tcp:8091
const String baseUrl = 'http://localhost:8091';

// Supabase Storage
const String supabaseUrl = 'https://xbeifcyhfgexckhohmdt.supabase.co';
const String supabaseBucket = 'products';
const String supabaseAnonKey =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InhiZWlmY3loZmdleGNraG9obWR0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTcyNzA0OTAsImV4cCI6MjExMjg0NjQ5MH0.R5sWKUWiU95vmIWc1O18ggRcgGySRgjSfDOEU15oBmk';

// URLs a las que Stripe redirige al terminar el pago
const String successUrl = 'https://checkout.success/done';
const String cancelUrl = 'https://checkout.cancel/cancel';
