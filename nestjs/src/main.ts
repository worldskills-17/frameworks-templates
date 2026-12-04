import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';

// Local development: load .env when present (gitignored). In the container the
// server sets the variables; values already in the environment take precedence.
try {
  process.loadEnvFile();
} catch {
  // no .env file
}

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  app.enableCors();
  const port = Number(process.env.PORT) || 80;
  await app.listen(port, '0.0.0.0');
  console.log(`NestJS listening on http://0.0.0.0:${port}`);
}

void bootstrap();
