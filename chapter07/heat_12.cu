/*
 * Copyright 1993-2010 NVIDIA Corporation.  All rights reserved.
 *
 * NVIDIA Corporation and its licensors retain all intellectual property and
 * proprietary rights in and to this software and related documentation.
 * Any use, reproduction, disclosure, or distribution of this software
 * and related documentation without an express license agreement from
 * NVIDIA Corporation is strictly prohibited.
 *
 * Please refer to the applicable NVIDIA end user license agreement (EULA)
 * associated with this source code for terms and conditions that govern
 * your use of this NVIDIA software.
 *
 */


#include "../common/book.h"
#include "../common/cpu_anim.h"
#include "cuda.h"

#define DIM      1024
#define PI       3.1415926535897932f
#define MAX_TEMP 1.0f
#define MIN_TEMP 0.0001f
#define SPEED    0.25f

// this kernel takes in a 2-d array of floats
// it updates the value-of-interest by a scaled value based
// on itself and its nearest neighbors
__global__ void blend_kernel(float *dst, cudaTextureObject_t texIn, cudaTextureObject_t texOut, bool dstOut)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    int left  = offset - 1;
    int right = offset + 1;
    if (x == 0)
        left++;
    if (x == DIM - 1)
        right--;

    int top    = offset - DIM;
    int bottom = offset + DIM;
    if (y == 0)
        top += DIM;
    if (y == DIM - 1)
        bottom -= DIM;

    float t, l, c, r, b;
    if (dstOut) {
        t = tex1D<float>(texIn, top);
        l = tex1D<float>(texIn, left);
        c = tex1D<float>(texIn, offset);
        r = tex1D<float>(texIn, right);
        b = tex1D<float>(texIn, bottom);
    }
    else {
        t = tex1D<float>(texOut, top);
        l = tex1D<float>(texOut, left);
        c = tex1D<float>(texOut, offset);
        r = tex1D<float>(texOut, right);
        b = tex1D<float>(texOut, bottom);
    }
    dst[offset] = c + SPEED * (t + b + r + l - 4 * c);
}

__global__ void copy_const_kernel(float *iptr, cudaTextureObject_t texConstSrc)
{
    // map from threadIdx/BlockIdx to pixel position
    int x      = threadIdx.x + blockIdx.x * blockDim.x;
    int y      = threadIdx.y + blockIdx.y * blockDim.y;
    int offset = x + y * blockDim.x * gridDim.x;

    float c = tex1D<float>(texConstSrc, offset);
    if (c != 0)
        iptr[offset] = c;
}

// globals needed by the update routine
struct DataBlock
{
    unsigned char *output_bitmap;
    float         *dev_inSrc;
    float         *dev_outSrc;
    float         *dev_constSrc;
    CPUAnimBitmap *bitmap;

    // Texture objects for CUDA 12+
    cudaTextureObject_t texIn;
    cudaTextureObject_t texOut;
    cudaTextureObject_t texConstSrc;

    cudaEvent_t start, stop;
    float       totalTime;
    float       frames;
};

void anim_gpu(DataBlock *d, int ticks)
{
    HANDLE_ERROR(cudaEventRecord(d->start, 0));
    dim3           blocks(DIM / 16, DIM / 16);
    dim3           threads(16, 16);
    CPUAnimBitmap *bitmap = d->bitmap;

    // since tex is global and bound, we have to use a flag to
    // select which is in/out per iteration
    volatile bool dstOut = true;
    for (int i = 0; i < 90; i++) {
        float *in, *out;
        if (dstOut) {
            in  = d->dev_inSrc;
            out = d->dev_outSrc;
        }
        else {
            out = d->dev_inSrc;
            in  = d->dev_outSrc;
        }
        copy_const_kernel<<<blocks, threads>>>(in, d->texConstSrc);
        blend_kernel<<<blocks, threads>>>(out, d->texIn, d->texOut, dstOut);
        dstOut = !dstOut;
    }

    // book.h에 정의된 float_to_color 커널을 호출하여 float 데이터를 컬러 비트맵으로 변환합니다.
    float_to_color<<<blocks, threads>>>(d->output_bitmap, d->dev_inSrc);

    // 디바이스의 비트맵 메모리를 호스트로 복사하여 화면에 표시합니다.
    HANDLE_ERROR(cudaMemcpy(bitmap->get_ptr(), d->output_bitmap, bitmap->image_size(), cudaMemcpyDeviceToHost));

    HANDLE_ERROR(cudaEventRecord(d->stop, 0));
    HANDLE_ERROR(cudaEventSynchronize(d->stop));
    float elapsedTime;
    HANDLE_ERROR(cudaEventElapsedTime(&elapsedTime, d->start, d->stop));
    d->totalTime += elapsedTime;
    ++d->frames;
    printf("Average Time per frame:  %3.1f ms\n", d->totalTime / d->frames);
}

// clean up memory allocated on the GPU
void anim_exit(DataBlock *d)
{
    // Destroy texture objects
    HANDLE_ERROR(cudaDestroyTextureObject(d->texIn));
    HANDLE_ERROR(cudaDestroyTextureObject(d->texOut));
    HANDLE_ERROR(cudaDestroyTextureObject(d->texConstSrc));

    HANDLE_ERROR(cudaFree(d->dev_inSrc));
    HANDLE_ERROR(cudaFree(d->dev_outSrc));
    HANDLE_ERROR(cudaFree(d->dev_constSrc));
    HANDLE_ERROR(cudaFree(d->output_bitmap));


    HANDLE_ERROR(cudaEventDestroy(d->start));
    HANDLE_ERROR(cudaEventDestroy(d->stop));
}


int main(void)
{
    DataBlock     data;
    CPUAnimBitmap bitmap(DIM, DIM, &data);
    data.bitmap    = &bitmap;
    data.totalTime = 0;
    data.frames    = 0;
    HANDLE_ERROR(cudaEventCreate(&data.start));
    HANDLE_ERROR(cudaEventCreate(&data.stop));

    int imageSize = bitmap.image_size();
    // float 데이터는 채널이 1개이므로 크기는 DIM*DIM*sizeof(float) 입니다.
    int floatSize = DIM * DIM * sizeof(float);

    HANDLE_ERROR(cudaMalloc((void **)&data.output_bitmap, imageSize));

    HANDLE_ERROR(cudaMalloc((void **)&data.dev_inSrc, floatSize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_outSrc, floatSize));
    HANDLE_ERROR(cudaMalloc((void **)&data.dev_constSrc, floatSize));

    // Create texture objects
    cudaResourceDesc resDesc;
    memset(&resDesc, 0, sizeof(resDesc));
    resDesc.resType = cudaResourceTypeLinear;
    // resDesc.res.linear.dataFormat = cudaChannelFormatKindFloat;
    // resDesc.res.linear.numChannels = 1;
    resDesc.res.linear.desc        = cudaCreateChannelDesc<float>();
    resDesc.res.linear.sizeInBytes = floatSize;

    cudaTextureDesc texDesc;
    memset(&texDesc, 0, sizeof(texDesc));
    texDesc.readMode       = cudaReadModeElementType;
    texDesc.addressMode[0] = cudaAddressModeClamp; // 1D 텍스처이므로 0 인덱스만 설정
    texDesc.filterMode     = cudaFilterModePoint;

    // Create texture object for dev_inSrc
    resDesc.res.linear.devPtr = data.dev_inSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texIn, &resDesc, &texDesc, NULL));

    // Create texture object for dev_outSrc
    resDesc.res.linear.devPtr = data.dev_outSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texOut, &resDesc, &texDesc, NULL));

    // Create texture object for dev_constSrc
    resDesc.res.linear.devPtr = data.dev_constSrc;
    HANDLE_ERROR(cudaCreateTextureObject(&data.texConstSrc, &resDesc, &texDesc, NULL));

    // initialize the constant data
    float *temp = (float *)malloc(floatSize);
    for (int i = 0; i < DIM * DIM; i++) {
        temp[i] = 0;
        int x   = i % DIM;
        int y   = i / DIM;
        if ((x > 300) && (x < 600) && (y > 310) && (y < 601))
            temp[i] = MAX_TEMP;
    }
    temp[DIM * 100 + 100] = (MAX_TEMP + MIN_TEMP) / 2;
    temp[DIM * 700 + 100] = MIN_TEMP;
    temp[DIM * 300 + 300] = MIN_TEMP;
    temp[DIM * 200 + 700] = MIN_TEMP;
    for (int y = 800; y < 900; y++) {
        for (int x = 400; x < 500; x++) {
            temp[x + y * DIM] = MIN_TEMP;
        }
    }
    HANDLE_ERROR(cudaMemcpy(data.dev_constSrc, temp, floatSize, cudaMemcpyHostToDevice));

    // initialize the input data
    for (int y = 800; y < DIM; y++) {
        for (int x = 0; x < 200; x++) {
            temp[x + y * DIM] = MAX_TEMP;
        }
    }
    HANDLE_ERROR(cudaMemcpy(data.dev_inSrc, temp, floatSize, cudaMemcpyHostToDevice));
    free(temp);

    bitmap.anim_and_exit((void (*)(void *, int))anim_gpu, (void (*)(void *))anim_exit);
}
