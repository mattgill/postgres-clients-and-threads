# Explain

Wanted to see the impact of Postgres versions over time. Thought Docker might make quick work of it but parameters of changed between the major versions over time.

Ultimately in the end I decided to just test 18 with multiple scale, clients and threads over 5 minute periods.

Tests run on an i5-8500 via a Proxmox VM with 16GB of RAM and a NVME M.2 SSD.

Worked with Copilot iteratively to accomplish the basics.

# Metholodgy

For a combo:
1. Seed the database
2. Prime it
3. Run Benchmark
4. If benchmark crashes out and/or performance drops by 20%, onto the next test bucket.

# Run Instructions

1. Docker must be installed
2. Clone repo
3. Run run-suite.sh

# PGBench Results

| Version | Scale | Duration | Client | Threads |    Transactions Per Second   |
|--------:|:-----:|:--------:|:------:|:-------:|:--------:|
| 18      | 10    | 300      | 4      | 1       | 2118.46 |
| 18      | 10    | 300      | 8      | 1       | 3104.00 |
| 18      | 10    | 300      | 4      | 2       | 2095.97 |
| 18      | 10    | 300      | 8      | 2       | 3071.41 |
| 18      | 10    | 300      | 4      | 4       | 2073.21 |
| 18      | 10    | 300      | 8      | 4       | 3076.83 |
| 18      | 10    | 300      | 16     | 4       | 2474.69 |
| 18      | 10    | 300      | 32     | 4       | 4380.13 |
| 18      | 10    | 300      | 64     | 4       | 4449.03 |
| 18      | 10    | 300      | 96     | 4       | 4361.97 |
| 18      | 100   | 300      | 4      | 1       |  507.00 |
| 18      | 100   | 300      | 8      | 1       | 3221.48 |
| 18      | 100   | 300      | 4      | 2       |  494.58 |
| 18      | 100   | 300      | 8      | 2       | 3225.12 |
| 18      | 100   | 300      | 4      | 4       | 2012.38 |
| 18      | 100   | 300      | 8      | 4       | 1500.61 |
| 18      | 100   | 300      | 16     | 4       | 1699.78 |
| 18      | 100   | 300      | 32     | 4       | 4848.38 |
| 18      | 100   | 300      | 64     | 4       | 5365.48 |
| 18      | 100   | 300      | 96     | 4       | 5483.81 |
| 18      | 200   | 300      | 4      | 1       | 1688.14 |
| 18      | 200   | 300      | 8      | 1       | 3198.76 |
| 18      | 200   | 300      | 4      | 2       | 2002.62 |
| 18      | 200   | 300      | 4      | 4       | 1987.23 |
| 18      | 200   | 300      | 8      | 4       | 1407.24 |
| 18      | 200   | 300      | 16     | 4       | 4208.54 |
| 18      | 200   | 300      | 32     | 4       | 4529.25 |
| 18      | 200   | 300      | 64     | 4       | 5132.70 |
| 18      | 200   | 300      | 96     | 4       | 5156.65 |
