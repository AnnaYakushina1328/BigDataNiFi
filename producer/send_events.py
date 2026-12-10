import csv
import json
import os
import time

from pathlib import Path
from kafka import KafkaProducer


BOOTSTRAP_SERVERS = os.getenv(
    "KAFKA_BOOTSTRAP_SERVERS",
    "kafka:29092"
)

TOPIC = os.getenv(
    "KAFKA_TOPIC",
    "sales_events"
)

DELAY = float(os.getenv("EVENT_DELAY", "0.001"))

DATA_DIR = Path("/data")


def main():
    producer = KafkaProducer(
        bootstrap_servers=BOOTSTRAP_SERVERS,
        key_serializer=lambda key: key.encode("utf-8"),
        value_serializer=lambda value: json.dumps(
            value,
            ensure_ascii=False
        ).encode("utf-8"),
        acks="all",
        retries=5
    )

    total = 0

    try:
        files = sorted(DATA_DIR.glob("*.csv"))

        if not files:
            raise RuntimeError("CSV files not found")

        for file in files:
            file_count = 0

            with file.open(
                encoding="utf-8-sig",
                newline=""
            ) as source:

                reader = csv.DictReader(source)

                for row_number, row in enumerate(
                    reader, start=1
                ):
                    event_id = f"{file.stem}:{row_number}"

                    row["event_id"] = event_id

                    producer.send(
                        TOPIC,
                        key=event_id,
                        value=row
                    ).get(timeout=30)

                    file_count += 1
                    total += 1

                    if total % 1000 == 0:
                        print("Sent events:", total)

                    if DELAY > 0:
                        time.sleep(DELAY)

            print(file.name, ":", file_count)

        producer.flush()

        print("\nTotal events sent:", total)

        if total != 10000:
            raise RuntimeError(
                f"Expected 10000 events, got {total}"
            )

    finally:
        producer.close()


if __name__ == "__main__":
    main()