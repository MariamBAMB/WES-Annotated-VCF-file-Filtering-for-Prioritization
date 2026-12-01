#!/usr/bin/env bash

# Stop the script if an error occurs
set -euo pipefail

echo "-----------------------------"
echo " WES Analysis: VCF filtering "
echo "-----------------------------"

# Check for bcftools
if ! command -v bcftools >/dev/null 2>&1; then
    echo "Error: bcftools is not installed."
    exit 1
fi

# Ask the user for the input VCF file
read -p "Enter VCF file: " INPUT_VCF

# Check that the input file exists
if [ ! -f "$INPUT_VCF" ]; then
    echo "Error: file not found."
    exit 1
fi

#Show the sample names in the VCF file

#echo
#echo "Sample names found in the VCF file:"

##bcftools query -l "$INPUT_VCF"

echo
#read -p "Enter the sample name to keep: " SAMPLE_NAME

# Ask the user for filtering values
read -p "Minimum QUALITY SCORE value [Defult = 30]: " MIN_QUAL
read -p "Minimum DEPTH value [Defult = 10]: " MIN_DP
read -p "Minimum GENOTYPE QUALITY value [Defult = 20]: " MIN_GQ
read -p "Maximum ALLELE FREQUENCY value [Defult = 0.01]: " MAX_AF

# Use default values if the user presses Enter
MIN_QUAL=${MIN_QUAL:-30}
MIN_DP=${MIN_DP:-10}
MIN_GQ=${MIN_GQ:-20}
MAX_AF=${MAX_AF:-0.01}

# Create the output file name
INPUT_BASENAME="${INPUT_VCF##*/}"
INPUT_STEM="${INPUT_BASENAME%.vcf.gz}"
INPUT_STEM="${INPUT_STEM%.vcf}"
OUTPUT_VCF="filtered_${INPUT_STEM}.vcf.gz"

# Build the filtering expression
FILTER_EXPRESSION="QUAL >= $MIN_QUAL && DP >= $MIN_DP && GQ >= $MIN_GQ && AF<=$MAX_AF && GT=\"alt\""

echo
echo "Filtering variants..."
echo

# Filter the VCF file
bcftools view \
    --include "$FILTER_EXPRESSION" \
    --output-type z \
    --output-file "$OUTPUT_VCF" \
    "$INPUT_VCF"

# Create an index for the compressed VCF file

bcftools index --tbi "$OUTPUT_VCF"

# Create three files based on the genotype.
# GT="hom" means homozygous.
# GT="het" means heterozygous.
# The third file contains any other genotype, such as a missing genotype.
OUTPUT_BASE="${OUTPUT_VCF%.vcf.gz}"

HOMOZYGOUS_VCF="${OUTPUT_BASE}_homozygous.vcf.gz"
HETEROZYGOUS_VCF="${OUTPUT_BASE}_heterozygous.vcf.gz"
OTHER_VCF="${OUTPUT_BASE}_other_genotypes.vcf.gz"

bcftools view \
    --include 'GT="hom"' \
    --output-type z \
    --output-file "$HOMOZYGOUS_VCF" \
    "$OUTPUT_VCF"

bcftools view \
    --include 'GT="het"' \
    --output-type z \
    --output-file "$HETEROZYGOUS_VCF" \
    "$OUTPUT_VCF"

# Create an index for each new compressed VCF file.
bcftools index --tbi "$HOMOZYGOUS_VCF"
bcftools index --tbi "$HETEROZYGOUS_VCF"

echo
echo "Filtering finished."
echo "  Output file: $OUTPUT_VCF"
echo "  Index file:  $OUTPUT_VCF.tbi"
echo "  Homozygous variants:    $HOMOZYGOUS_VCF"
echo "  Heterozygous variants:  $HETEROZYGOUS_VCF"


